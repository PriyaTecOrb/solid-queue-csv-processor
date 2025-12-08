A development-ready Rails 8 application demonstrating background job processing using Solid Queue for CSV import/export operations with real-time progress tracking.

## 📋 Table of Contents

- [Overview]
- [Why Solid Queue?]
- [When to Use This Pattern]
- [Architecture]
- [Features]
- [Tech Stack]
- [Prerequisites]
- [Installation]
- [Configuration]

## 🎯 Overview

This application demonstrates a **production-grade CSV processing system** built with Rails 8 and Solid Queue. It handles bulk data import/export operations asynchronously, providing real-time progress tracking and comprehensive error handling.

### What It Does

- **Import CSV files** with validation, error reporting, and progress tracking
- **Export data to CSV** with filtering and custom queries
- **Process jobs in background** without blocking the web server
- **Real-time UI updates** via Turbo Streams (no polling, no page refresh)
- **Retry failed jobs** with exponential backoff
- **Error reporting** with downloadable CSV of failed records
- **Job monitoring** with dashboard and statistics


## Why Solid Queue?

### The Problem with Traditional Solutions

**Before Rails 8**, background job processing required external dependencies:

```ruby
# Traditional approach (requires Redis)
gem 'sidekiq'  # or 'resque', 'delayed_job'

# Problems:
# Additional infrastructure (Redis server)
# More moving parts = more failure points
# Extra operational costs
# Complex deployment setup
# Redis memory management
# Network latency between Rails and Redis
```

### The Solid Queue Advantage

**Rails 8** introduced Solid Queue as a **database-backed** job processor:

```ruby
# Modern Rails 8 approach (no Redis needed!)
gem 'solid_queue'  # Built into Rails 8

# Benefits:
# Uses your existing database (PostgreSQL/MySQL)
# Zero additional infrastructure
# ACID transactions for job reliability
# Persistent job history
# SQL-queryable job data
# Simpler deployment
# Lower operational costs
```

### Technical Comparison

| Feature | Sidekiq (Redis) | Solid Queue (DB) |
|---------|----------------|------------------|
| **Infrastructure** | Rails + Redis | Rails only |
| **Persistence** | Optional (AOF/RDB) | Built-in (ACID) |
| **Query Jobs** | Limited | Full SQL |
| **Job History** | Requires Pro | Built-in |
| **Failure Handling** | In-memory | Database-backed |
| **Cost** | $$$ (Redis hosting) | $ (existing DB) |
| **Deployment** | 2+ services | 1 service |
| **Transaction Safety** | No | Yes |

### When to Choose Solid Queue

**Perfect For:**
- **Startups**: Minimize infrastructure complexity and costs
- **Small-to-medium apps**: Up to ~100 jobs/second (sufficient for 95% of apps)
- **Data integrity critical**: ACID transactions prevent job loss
- **Simpler operations**: One less service to manage
- **Cost-sensitive**: Eliminate Redis hosting fees

**Consider Redis-based (Sidekiq) When:**
- **High throughput**: > 1000 jobs/second sustained
- **Sub-second latency**: Need millisecond job pickup times
- **Existing Redis**: Already have Redis for caching
- **Legacy codebase**: Migrating from established Sidekiq setup

### Real-World Performance

**Solid Queue handles:**
- 10-100 jobs/second: Excellent performance
- 100-500 jobs/second: Good with proper tuning
- 1000+ jobs/second: Consider Redis-based solutions

**For context:** Most Rails applications process < 50 jobs/second, making Solid Queue the optimal choice.

---

## When to Use This Pattern

### Background Job Use Cases

#### **Ideal Scenarios (Always Use Background Jobs)**

1. **Time-consuming operations** (> 500ms)
   ```ruby
   # Bad: Blocks web request for 5+ seconds
   def create
     @users = parse_csv_and_import(params[:file])  # 5 seconds
     redirect_to users_path
   end
   
   # Good: Returns immediately
   def create
     ImportCsvJob.perform_later(params[:file].path)
     redirect_to imports_path, notice: "Import started"
   end
   ```

2. **External API calls**
   ```ruby
   # Send emails, call payment processors, webhooks
   PaymentProcessor.charge(order)     # Blocks request
   ChargePaymentJob.perform_later(order.id)  # Non-blocking
   ```

3. **Bulk operations**
   ```ruby
   # Process thousands of records
   User.find_each { |u| u.update_stats }  # Timeout
   UpdateUserStatsJob.perform_later       # Background
   ```

4. **Scheduled tasks**
   ```ruby
   # Daily reports, cleanups, reminders
   DailyReportJob.set(wait: 1.day).perform_later
   ```

5. **Retry-able operations**
   ```ruby
   # Operations that might fail and need retries
   class SendEmailJob < ApplicationJob
     retry_on Net::SMTPServerBusy, wait: :exponentially_longer
   end
   ```

## Architecture

### System Flow

```
┌─────────────┐
│   Browser   │
└──────┬──────┘
       │ 1. Upload CSV
       ▼
┌─────────────────┐
│ Rails Controller│
└──────┬──────────┘
       │ 2. Create Import record
       │ 3. Queue job
       ▼
┌──────────────────┐      ┌─────────────────┐
│  Solid Queue     │◄────►│    Database     │
│  (Job Processor) │      │  (MySQL/Postgres)│
└──────┬───────────┘      └─────────────────┘
       │ 4. Process job
       │ 5. Update progress
       ▼
┌──────────────────┐
│   Background     │
│   Job Worker     │
└──────┬───────────┘
       │ 6. Broadcast updates
       ▼
┌──────────────────┐
│  Turbo Streams   │
│  (WebSocket)     │
└──────┬───────────┘
       │ 7. Real-time UI update
       ▼
┌──────────────────┐
│     Browser      │
│  (No refresh!)   │
└──────────────────┘
```

### Component Breakdown

#### 1. **Web Layer (Rails Controllers)**
```ruby
# app/controllers/imports_controller.rb
def create
  @import = Import.new(import_params)
  @import.filename = params[:file].original_filename
  
  if @import.save
    ImportCsvJob.perform_later(@import.id)  # Queue the job
    redirect_to imports_path, notice: "Import queued!"
  end
end
```

**Responsibilities:**
- Handle HTTP requests
- Validate user input
- Queue background jobs
- Return immediate responses

#### 2. **Job Layer (ActiveJob)**
```ruby
# app/jobs/import_csv_job.rb
class ImportCsvJob < ApplicationJob
  queue_as :default
  retry_on StandardError, wait: :exponentially_longer, attempts: 3
  
  def perform(import_id)
    import = Import.find(import_id)
    # Process CSV...
    broadcast_progress(import)  # Real-time updates
  end
end
```

**Responsibilities:**
- Process CSV files
- Update progress in database
- Handle errors gracefully
- Broadcast real-time updates

#### 3. **Queue Layer (Solid Queue)**
```yaml
# config/queue.yml
development:
  dispatchers:
    - polling_interval: 2      # Check for jobs every 2 seconds
      batch_size: 50           # Process up to 50 jobs at once
  workers:
    - queues: default,exports  # Process these queues
      threads: 1               # 1 thread per worker
      processes: 1             # 1 worker process
      polling_interval: 1      # Check queue every second
```

**Responsibilities:**
- Store jobs in database
- Schedule job execution
- Manage job lifecycle (pending → processing → completed)
- Handle failures and retries

#### 4. **Real-Time Layer (Turbo Streams)**
```erb
<!-- app/views/layouts/application.html.erb -->
<%= turbo_stream_from "imports" %>  <!-- Subscribe to updates -->

<!-- app/jobs/import_csv_job.rb -->
Turbo::StreamsChannel.broadcast_replace_to(
  "imports",
  target: "import_#{import.id}",
  partial: "imports/import",
  locals: { import: import }
)
```

**Responsibilities:**
- WebSocket connection management
- Push updates to browser
- Update UI without page refresh

---

## ✨ Features

### 1. CSV Import
- **File Upload**: Drag-and-drop or file picker
- **Validation**: Email format, phone format, required fields
- **Progress Tracking**: Real-time row-by-row updates
- **Error Handling**: Downloadable CSV of failed rows with reasons
- **Duplicate Detection**: Skip or update existing records
- **Batch Processing**: Process large files in chunks

### 2. CSV Export
- **Filtering**: Date ranges, search queries, custom conditions
- **Background Processing**: Handle large datasets (10K+ rows)
- **Download Links**: Secure, time-limited download URLs
- **Multiple Formats**: CSV, Excel (future)
- **Scheduled Exports**: Daily/weekly automated exports (future)

### 3. Real-Time Dashboard
- **Job Statistics**: Total jobs, success rate, average duration
- **Live Progress**: Watch jobs process in real-time
- **Job History**: Searchable, filterable job logs
- **System Health**: Queue size, worker status, error rate

### 4. Error Management
- **Automatic Retries**: Exponential backoff (1s, 2s, 4s, 8s...)
- **Dead Letter Queue**: Jobs that failed after max retries
- **Error Reports**: Detailed error messages with stack traces
- **Manual Retry**: Re-queue failed jobs from UI

### 5. Performance Optimizations
- **Batch Updates**: Update 100 rows at once vs. 1-by-1
- **Database Indexing**: Optimized for common queries
- **Connection Pooling**: Reuse database connections
- **Memory Management**: Stream large files, don't load all at once

---

## 🛠️ Tech Stack

### Core Framework
- **Rails 8.0.4** - Latest Rails with Solid Queue support
- **Ruby 3.2+** - Modern Ruby with performance improvements
- **MySQL 8.0** - ACID-compliant databases

### Background Jobs
- **Solid Queue 1.2.4** - Database-backed job processor
- **ActiveJob** - Rails' job abstraction layer

### Real-Time Features
- **Turbo Streams** - WebSocket-based live updates
- **Action Cable** - WebSocket server for Rails
- **Hotwire** - HTML-over-the-wire approach

### Frontend
- **Tailwind CSS 3.4** - Utility-first CSS framework
- **Stimulus JS** - Modest JavaScript framework
- **Importmap** - Modern JavaScript without bundlers

### File Processing
- **ActiveStorage** - File upload/attachment handling
- **Ruby CSV** - Built-in CSV parsing library

### Additional Libraries
- **Kaminari** - Pagination
- **Faker** - Test data generation

---

## 📦 Prerequisites

### Required Software

```bash
# Ruby 3.2 or higher
ruby --version
# ruby 3.2.4

# Rails 8.0 or higher
rails --version
# Rails 8.0.4

# MySQL 8.0+ OR PostgreSQL 14+
mysql --version
# mysql  Ver 8.0.35

# Node.js 18+ (for asset compilation)
node --version
# v18.17.0

# Yarn (optional, for package management)
yarn --version
# 1.22.19
```

### System Requirements

**Development:**
- RAM: 4GB minimum, 8GB recommended
- Disk: 2GB free space
- CPU: 2+ cores recommended

**Production:**
- RAM: 8GB minimum (depends on job volume)
- Disk: 10GB+ (for file storage)
- CPU: 4+ cores (1 worker per core recommended)

---

## 🚀 Installation

### 1. Clone Repository

```bash
git clone https://github.com/yourusername/csv-processor.git
cd csv-processor
```

### 2. Install Dependencies

```bash
# Install Ruby gems
bundle install

# Install JavaScript dependencies (if using npm/yarn)
yarn install
# or
npm install
```

### 3. Database Setup

```bash
# Create database
rails db:create

# Run migrations (includes Solid Queue tables)
rails db:migrate

# Seed sample data (optional)
rails db:seed
```

### 4. Configuration

```bash
# Copy environment variables
cp .env.example .env

# Edit credentials (optional)
EDITOR="code --wait" rails credentials:edit
```

### 5. Start Services

**Option A: Using Async Adapter (Simple)**
```bash
# Edit config/environments/development.rb
# Set: config.active_job.queue_adapter = :async

# Start Rails server (jobs run in-process)
bin/rails server
```

**Option B: Using Solid Queue (Production-like)**
```bash
# Terminal 1: Start Rails server
bin/rails server

# Terminal 2: Start Solid Queue worker
bin/jobs
```

### 6. Access Application

Open your browser:
```
http://localhost:3000
```

---

## ⚙️ Configuration

### Solid Queue Configuration

```yaml
# config/queue.yml
production:
  dispatchers:
    - polling_interval: 1       # How often to check for new jobs (seconds)
      batch_size: 500           # Max jobs to fetch at once
  workers:
    - queues: "*"               # Process all queues
      threads: 5                # 5 concurrent threads
      processes: 3              # 3 worker processes
      polling_interval: 0.1     # Poll queue every 100ms

development:
  dispatchers:
    - polling_interval: 2
      batch_size: 50
  workers:
    - queues: default,exports   # Specific queues
      threads: 1
      processes: 1
      polling_interval: 1
```

**Configuration Explained:**

- **polling_interval**: How often workers check for new jobs
  - Lower = faster job pickup, higher CPU usage
  - Higher = slower job pickup, lower CPU usage
  - Recommended: 1-2 seconds for most apps

- **batch_size**: Max jobs to fetch in one query
  - Higher = better throughput, more memory
  - Lower = less memory, more DB queries
  - Recommended: 50-100 for development, 500+ for production

- **threads**: Concurrent jobs per worker process
  - More threads = more jobs processed simultaneously
  - Limited by database connection pool
  - Recommended: 3-5 threads per process

- **processes**: Number of worker processes
  - More processes = more CPU cores utilized
  - Each process has its own thread pool
  - Recommended: 1 per CPU core


### Environment Variables

```bash

# Production
SECRET_KEY_BASE=your_secret_key_here
DATABASE_USERNAME=app_user
DATABASE_PASSWORD=secure_password
DATABASE_HOST=db.example.com

# Storage (if using S3)
AWS_ACCESS_KEY_ID=your_key
AWS_SECRET_ACCESS_KEY=your_secret
AWS_REGION=us-east-1
AWS_BUCKET=csv-processor-uploads
```