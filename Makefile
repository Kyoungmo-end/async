# =========================
#   Rust & Go Universal Makefile
# =========================
# 사용법 예)
#   make run
#   make run ARGS="--port 8080"
#   make build RELEASE=1
#   make test
#   make fmt
#   make lint
#   LANG 강제: make run LANG=rust  /  make run LANG=go

# ---- Config (공통) ----
LANG     ?= auto            # auto | rust | go
BIN      ?= app             # 단일파일 모드 결과물 이름
ARGS     ?=                 # run 시 프로그램 인자
RELEASE  ?= 0               # 1: 최적화 빌드(Release)

# Go 옵션
PKG      ?= ./...           # go test / fmt 범위

# ---- Auto-detect ----
DETECTED_LANG := $(shell \
  if [ "$(LANG)" = "rust" ] || [ "$(LANG)" = "go" ]; then echo $(LANG); \
  elif [ -f Cargo.toml ] || ls *.rs >/dev/null 2>&1; then echo rust; \
  elif [ -f go.mod ]     || ls *.go >/dev/null 2>&1; then echo go; \
  else echo unknown; fi )

RS_FILE := $(firstword $(wildcard *.rs))
GO_FILE := $(firstword $(wildcard *.go))

# ---- Public Targets (Dispatcher) ----
.PHONY: help info build run test clean fmt lint

help:
	@echo "Detected: LANG=$(DETECTED_LANG)"
	@echo ""
	@echo "Targets: build | run | test | clean | fmt | lint"
	@echo "Flags:   LANG=auto|rust|go  RELEASE=0|1  ARGS='<program args>'  PKG=$(PKG)"
	@echo ""
	@echo "Examples:"
	@echo "  make run                          # 자동 감지 후 실행"
	@echo "  make run ARGS='--flag 123'        # 실행 인자 전달"
	@echo "  make build RELEASE=1              # 릴리즈 빌드"
	@echo "  make test                         # 언어별 테스트"
	@echo "  make fmt | make lint              # 포맷/린트(가능 시)"

info:
	@$(MAKE) --no-print-directory help

build:
	@case "$(DETECTED_LANG)" in \
	  rust) $(MAKE) --no-print-directory build-rust RELEASE=$(RELEASE) ;; \
	  go)   $(MAKE) --no-print-directory build-go   RELEASE=$(RELEASE) ;; \
	  *)    echo "Cannot detect language. Put Cargo.toml or go.mod, or set LANG=rust|go"; exit 1 ;; \
	esac

run:
	@case "$(DETECTED_LANG)" in \
	  rust) $(MAKE) --no-print-directory run-rust ARGS="$(ARGS)" RELEASE=$(RELEASE) ;; \
	  go)   $(MAKE) --no-print-directory run-go   ARGS="$(ARGS)" RELEASE=$(RELEASE) ;; \
	  *)    echo "Cannot detect language. Put Cargo.toml or go.mod, or set LANG=rust|go"; exit 1 ;; \
	esac

test:
	@case "$(DETECTED_LANG)" in \
	  rust) $(MAKE) --no-print-directory test-rust ;; \
	  go)   $(MAKE) --no-print-directory test-go   PKG="$(PKG)" ;; \
	  *)    echo "Cannot detect language. Put Cargo.toml or go.mod, or set LANG=rust|go"; exit 1 ;; \
	esac

clean:
	@case "$(DETECTED_LANG)" in \
	  rust) $(MAKE) --no-print-directory clean-rust ;; \
	  go)   $(MAKE) --no-print-directory clean-go   ;; \
	  *)    echo "Cannot detect language. Put Cargo.toml or go.mod, or set LANG=rust|go"; exit 1 ;; \
	esac

fmt:
	@case "$(DETECTED_LANG)" in \
	  rust) $(MAKE) --no-print-directory fmt-rust ;; \
	  go)   $(MAKE) --no-print-directory fmt-go   PKG="$(PKG)" ;; \
	  *)    echo "Cannot detect language. Put Cargo.toml or go.mod, or set LANG=rust|go"; exit 1 ;; \
	esac

lint:
	@case "$(DETECTED_LANG)" in \
	  rust) $(MAKE) --no-print-directory lint-rust ;; \
	  go)   $(MAKE) --no-print-directory lint-go   ;; \
	  *)    echo "Cannot detect language. Put Cargo.toml or go.mod, or set LANG=rust|go"; exit 1 ;; \
	esac

# ---- Rust ----
.PHONY: build-rust run-rust test-rust clean-rust fmt-rust lint-rust

build-rust:
ifneq ($(wildcard Cargo.toml),)
	cargo build $(if $(filter 1,$(RELEASE)),--release)
else
	test -n "$(RS_FILE)" || (echo "No .rs file found" && exit 1)
	rustc $(RS_FILE) -o $(BIN)
endif

run-rust:
ifneq ($(wildcard Cargo.toml),)
	cargo run $(if $(filter 1,$(RELEASE)),--release) -- $(ARGS)
else
	$(MAKE) --no-print-directory build-rust RELEASE=$(RELEASE)
	./$(BIN) $(ARGS)
endif

test-rust:
ifneq ($(wildcard Cargo.toml),)
	cargo test
else
	@echo "No cargo project; no tests to run (single-file)."
endif

clean-rust:
ifneq ($(wildcard Cargo.toml),)
	cargo clean
else
	rm -f $(BIN)
endif

fmt-rust:
ifneq ($(wildcard Cargo.toml),)
	cargo fmt
else
	test -n "$(RS_FILE)" && rustfmt $(RS_FILE) || echo "No .rs file to format."
endif

lint-rust:
ifneq ($(wildcard Cargo.toml),)
	cargo clippy -- -D warnings || true
else
	@echo "Clippy not available for single-file; skipping."
endif

# ---- Go ----
.PHONY: build-go run-go test-go clean-go fmt-go lint-go

build-go:
ifneq ($(wildcard go.mod),)
	go build $(if $(filter 1,$(RELEASE)),-ldflags "-s -w") ./...
else
	test -n "$(GO_FILE)" || (echo "No .go file found" && exit 1)
	go build -o $(BIN) $(GO_FILE)
endif

run-go:
ifneq ($(wildcard go.mod),)
	go run . $(ARGS)
else
	test -n "$(GO_FILE)" || (echo "No .go file found" && exit 1)
	go run $(GO_FILE) $(ARGS)
endif

test-go:
	go test $(PKG) -v

clean-go:
ifneq ($(wildcard go.mod),)
	go clean -cache -testcache -modcache
endif
	rm -f $(BIN)

fmt-go:
	go fmt $(PKG)

lint-go:
	@golangci-lint run || echo "Install golangci-lint to enable linting"

# ==== Custom Dev Routines ====
.PHONY: all dev

# 전체 루틴: 빌드 → 테스트 → 포맷 → 린트
all: build test fmt lint

# 개발용 별칭 (all 과 동일)
dev: all
