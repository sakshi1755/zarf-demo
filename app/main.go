// Command server is a very small web app used to demonstrate a secure release.
package main

import (
	"fmt"
	"log"
	"net/http"
	"time"
)

// version is set at build time with -ldflags "-X main.version=..."
var version = "dev"

func handler() http.Handler {
	mux := http.NewServeMux()
	mux.HandleFunc("GET /{$}", func(w http.ResponseWriter, _ *http.Request) {
		fmt.Fprintf(w, "Secure delivery demo %s\n", version)
	})
	mux.HandleFunc("GET /health", func(w http.ResponseWriter, _ *http.Request) {
		fmt.Fprintln(w, "healthy")
	})
	return mux
}

func main() {
	srv := &http.Server{Addr: ":8080", Handler: handler(), ReadHeaderTimeout: 5 * time.Second}
	log.Printf("secure-demo %s listening on %s", version, srv.Addr)
	log.Fatal(srv.ListenAndServe())
}
