// Command api is a minimal, production-hardened HTTP API for the Deplyra
// 3-tier AWS reference architecture. It exposes health, hello and db-check
// endpoints and is designed to run as a non-root, read-only container on EKS.
package main

import (
	"context"
	"database/sql"
	"encoding/json"
	"errors"
	"log/slog"
	"net/http"
	"os"
	"os/signal"
	"syscall"
	"time"

	_ "github.com/lib/pq"
)

const (
	readHeaderTimeout = 5 * time.Second
	readTimeout       = 10 * time.Second
	writeTimeout      = 10 * time.Second
	idleTimeout       = 120 * time.Second
	shutdownTimeout   = 15 * time.Second
	dbPingTimeout     = 3 * time.Second
)

// server holds shared dependencies for the HTTP handlers.
type server struct {
	log    *slog.Logger
	appEnv string
	// db is nil when DATABASE_URL is unset. Handlers must tolerate a nil db.
	db *sql.DB
}

func getenv(key, fallback string) string {
	if v := os.Getenv(key); v != "" {
		return v
	}
	return fallback
}

// writeJSON serialises v as JSON with the given status code. Errors are logged
// but never propagated to the client beyond the status code already chosen.
func (s *server) writeJSON(w http.ResponseWriter, status int, v any) {
	w.Header().Set("Content-Type", "application/json")
	w.WriteHeader(status)
	if err := json.NewEncoder(w).Encode(v); err != nil {
		s.log.Error("failed to encode response", slog.String("error", err.Error()))
	}
}

// healthHandler is used by Kubernetes probes. It MUST NOT depend on the DB.
func (s *server) healthHandler(w http.ResponseWriter, _ *http.Request) {
	s.writeJSON(w, http.StatusOK, map[string]string{"status": "ok"})
}

func (s *server) helloHandler(w http.ResponseWriter, _ *http.Request) {
	s.writeJSON(w, http.StatusOK, map[string]string{
		"message": "hello from deplyra",
		"env":     s.appEnv,
	})
}

// dbHandler pings the database. It returns 503 (never crashes) when the DB is
// unconfigured or unreachable so that a data-tier outage cannot take down the
// app tier's process.
func (s *server) dbHandler(w http.ResponseWriter, r *http.Request) {
	if s.db == nil {
		s.log.Warn("db check requested but DATABASE_URL is unset")
		s.writeJSON(w, http.StatusServiceUnavailable, map[string]string{"database": "unreachable"})
		return
	}

	ctx, cancel := context.WithTimeout(r.Context(), dbPingTimeout)
	defer cancel()

	if err := s.db.PingContext(ctx); err != nil {
		s.log.Error("database ping failed", slog.String("error", err.Error()))
		s.writeJSON(w, http.StatusServiceUnavailable, map[string]string{"database": "unreachable"})
		return
	}

	s.writeJSON(w, http.StatusOK, map[string]string{"database": "reachable"})
}

// logMiddleware emits one structured log line per request.
func (s *server) logMiddleware(next http.Handler) http.Handler {
	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		start := time.Now()
		next.ServeHTTP(w, r)
		s.log.Info("request",
			slog.String("method", r.Method),
			slog.String("path", r.URL.Path),
			slog.String("remote", r.RemoteAddr),
			slog.Duration("duration", time.Since(start)),
		)
	})
}

func (s *server) routes() http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("GET /health", s.healthHandler)
	mux.HandleFunc("GET /api/hello", s.helloHandler)
	mux.HandleFunc("GET /api/db", s.dbHandler)
	return s.logMiddleware(mux)
}

func main() {
	log := slog.New(slog.NewJSONHandler(os.Stdout, &slog.HandlerOptions{Level: slog.LevelInfo}))

	port := getenv("PORT", "8080")
	appEnv := getenv("APP_ENV", "dev")

	srv := &server{
		log:    log,
		appEnv: appEnv,
	}

	// The DB is optional. An unset or invalid DATABASE_URL must not stop the
	// API from serving health and hello. sql.Open does not establish a
	// connection, so a bad URL is only surfaced later by /api/db.
	if dsn := os.Getenv("DATABASE_URL"); dsn != "" {
		db, err := sql.Open("postgres", dsn)
		if err != nil {
			log.Error("failed to initialise database handle; /api/db will report unreachable",
				slog.String("error", err.Error()))
		} else {
			db.SetMaxOpenConns(10)
			db.SetMaxIdleConns(5)
			db.SetConnMaxLifetime(30 * time.Minute)
			srv.db = db
			defer db.Close()
		}
	} else {
		log.Warn("DATABASE_URL is unset; /api/db will report unreachable")
	}

	httpServer := &http.Server{
		Addr:              "0.0.0.0:" + port,
		Handler:           srv.routes(),
		ReadHeaderTimeout: readHeaderTimeout,
		ReadTimeout:       readTimeout,
		WriteTimeout:      writeTimeout,
		IdleTimeout:       idleTimeout,
	}

	// Graceful shutdown on SIGTERM/SIGINT.
	ctx, stop := signal.NotifyContext(context.Background(), syscall.SIGTERM, syscall.SIGINT)
	defer stop()

	go func() {
		log.Info("starting server",
			slog.String("addr", httpServer.Addr),
			slog.String("env", appEnv),
		)
		if err := httpServer.ListenAndServe(); err != nil && !errors.Is(err, http.ErrServerClosed) {
			log.Error("server error", slog.String("error", err.Error()))
			stop()
		}
	}()

	<-ctx.Done()
	log.Info("shutdown signal received, draining connections")

	shutdownCtx, cancel := context.WithTimeout(context.Background(), shutdownTimeout)
	defer cancel()

	if err := httpServer.Shutdown(shutdownCtx); err != nil {
		log.Error("graceful shutdown failed", slog.String("error", err.Error()))
		os.Exit(1)
	}
	log.Info("shutdown complete")
}
