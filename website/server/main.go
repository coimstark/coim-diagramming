package main

import (
	"compress/gzip"
	"context"
	"errors"
	"io"
	"log"
	"mime"
	"net/http"
	"os"
	"os/signal"
	"path"
	"path/filepath"
	"strings"
	"syscall"
	"time"
)

func isCompressible(ext string) bool {
	switch strings.ToLower(ext) {
	case ".html", ".css", ".js", ".json", ".svg", ".txt", ".xml":
		return true
	default:
		return false
	}
}

func addSecurityHeaders(h http.Header) {
	h.Set("X-Content-Type-Options", "nosniff")
	h.Set("X-Frame-Options", "SAMEORIGIN")
	h.Set("Referrer-Policy", "strict-origin-when-cross-origin")
	h.Set("Permissions-Policy", "camera=(), microphone=(), geolocation=()")
}

func setCacheHeader(h http.Header, reqPath, ext string) {
	if strings.HasPrefix(reqPath, "/assets/") {
		h.Set("Cache-Control", "public, max-age=86400")
		return
	}
	switch strings.ToLower(ext) {
	case ".html", ".json":
		h.Set("Cache-Control", "public, max-age=300")
	}
}

func serveFile(w http.ResponseWriter, r *http.Request, filePath, reqPath string, status int) {
	ext := filepath.Ext(filePath)
	ct := mime.TypeByExtension(ext)
	if ct == "" {
		switch strings.ToLower(ext) {
		case ".html":
			ct = "text/html; charset=utf-8"
		case ".css":
			ct = "text/css; charset=utf-8"
		case ".js":
			ct = "application/javascript; charset=utf-8"
		case ".json":
			ct = "application/json; charset=utf-8"
		case ".svg":
			ct = "image/svg+xml"
		case ".png":
			ct = "image/png"
		case ".ico":
			ct = "image/x-icon"
		default:
			ct = "application/octet-stream"
		}
	}

	f, err := os.Open(filePath)
	if err != nil {
		http.Error(w, "Internal Server Error", http.StatusInternalServerError)
		return
	}
	defer f.Close()

	info, err := f.Stat()
	if err != nil {
		http.Error(w, "Internal Server Error", http.StatusInternalServerError)
		return
	}

	h := w.Header()
	addSecurityHeaders(h)
	setCacheHeader(h, reqPath, ext)
	h.Set("Content-Type", ct)

	if isCompressible(ext) && strings.Contains(r.Header.Get("Accept-Encoding"), "gzip") && r.Method != http.MethodHead {
		h.Set("Content-Encoding", "gzip")
		h.Add("Vary", "Accept-Encoding")
		h.Del("Content-Length")
		w.WriteHeader(status)
		gz, err := gzip.NewWriterLevel(w, gzip.DefaultCompression)
		if err != nil {
			_, _ = io.Copy(w, f)
			return
		}
		defer gz.Close()
		_, _ = io.Copy(gz, f)
		return
	}

	if status != http.StatusOK {
		w.WriteHeader(status)
		if r.Method != http.MethodHead {
			_, _ = io.Copy(w, f)
		}
		return
	}

	http.ServeContent(w, r, info.Name(), info.ModTime(), f)
}

func makeHandler(rootDir string) http.Handler {
	absRoot, err := filepath.Abs(rootDir)
	if err != nil {
		log.Fatalf("invalid WWW_DIR %q: %v", rootDir, err)
	}
	notFoundPath := filepath.Join(absRoot, "404.html")

	return http.HandlerFunc(func(w http.ResponseWriter, r *http.Request) {
		if r.Method != http.MethodGet && r.Method != http.MethodHead {
			addSecurityHeaders(w.Header())
			w.Header().Set("Allow", "GET, HEAD")
			http.Error(w, "Method Not Allowed", http.StatusMethodNotAllowed)
			return
		}

		rawPath := r.URL.Path
		if rawPath == "" {
			rawPath = "/"
		}
		cleanPath := path.Clean("/" + rawPath)
		rel := strings.TrimPrefix(cleanPath, "/")
		target := filepath.Join(absRoot, filepath.FromSlash(rel))

		// Defense-in-depth path traversal check.
		if target != absRoot && !strings.HasPrefix(target, absRoot+string(filepath.Separator)) {
			addSecurityHeaders(w.Header())
			http.Error(w, "Forbidden", http.StatusForbidden)
			return
		}

		info, err := os.Stat(target)
		if err == nil && info.IsDir() {
			indexFile := filepath.Join(target, "index.html")
			if idxInfo, idxErr := os.Stat(indexFile); idxErr == nil && !idxInfo.IsDir() {
				if rawPath != "/" && !strings.HasSuffix(rawPath, "/") {
					dest := cleanPath + "/"
					if r.URL.RawQuery != "" {
						dest += "?" + r.URL.RawQuery
					}
					addSecurityHeaders(w.Header())
					http.Redirect(w, r, dest, http.StatusMovedPermanently)
					return
				}
				serveFile(w, r, indexFile, cleanPath+"/", http.StatusOK)
				return
			}
		}

		if err == nil && !info.IsDir() {
			serveFile(w, r, target, cleanPath, http.StatusOK)
			return
		}

		if nfInfo, nfErr := os.Stat(notFoundPath); nfErr == nil && !nfInfo.IsDir() {
			serveFile(w, r, notFoundPath, "/404.html", http.StatusNotFound)
			return
		}

		addSecurityHeaders(w.Header())
		http.NotFound(w, r)
	})
}

func main() {
	port := os.Getenv("PORT")
	if port == "" {
		port = "8080"
	}
	wwwDir := os.Getenv("WWW_DIR")
	if wwwDir == "" {
		wwwDir = "/srv/www"
	}

	srv := &http.Server{
		Addr:              ":" + port,
		Handler:           makeHandler(wwwDir),
		ReadHeaderTimeout: 5 * time.Second,
		ReadTimeout:       10 * time.Second,
		WriteTimeout:      30 * time.Second,
		IdleTimeout:       60 * time.Second,
	}

	ctx, stop := signal.NotifyContext(context.Background(), syscall.SIGINT, syscall.SIGTERM)
	defer stop()

	go func() {
		log.Printf("coim-site listening on :%s serving %s", port, wwwDir)
		if err := srv.ListenAndServe(); err != nil && !errors.Is(err, http.ErrServerClosed) {
			log.Fatalf("server error: %v", err)
		}
	}()

	<-ctx.Done()
	shutdownCtx, cancel := context.WithTimeout(context.Background(), 5*time.Second)
	defer cancel()
	if err := srv.Shutdown(shutdownCtx); err != nil {
		log.Printf("graceful shutdown error: %v", err)
	}
}
