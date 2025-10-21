#!/bin/bash

##############################################################################
# WordPress Backup Script
# For The Open Website Forum Project
#
# This script creates backups of WordPress files and database
#
# Usage: ./backup.sh [options]
#   Options:
#     -f, --files-only     Backup only files
#     -d, --database-only  Backup only database
#     -k, --keep DAYS      Keep backups for N days (default: 30)
#
# Recommended: Add to crontab for automatic backups
# Example: 0 2 * * * /path/to/backup.sh >/dev/null 2>&1
##############################################################################

set -e  # Exit on error

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configuration
BACKUP_DIR="backups"
DATE=$(date +%Y%m%d_%H%M%S)
KEEP_DAYS=30
BACKUP_FILES=true
BACKUP_DATABASE=true

# Functions
print_success() {
    echo -e "${GREEN}✓ $1${NC}"
}

print_error() {
    echo -e "${RED}✗ $1${NC}"
}

print_warning() {
    echo -e "${YELLOW}! $1${NC}"
}

print_info() {
    echo -e "${BLUE}→ $1${NC}"
}

show_usage() {
    echo "Usage: $0 [options]"
    echo ""
    echo "Options:"
    echo "  -f, --files-only       Backup only files"
    echo "  -d, --database-only    Backup only database"
    echo "  -k, --keep DAYS        Keep backups for N days (default: 30)"
    echo "  -h, --help             Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0                     # Full backup (files + database)"
    echo "  $0 -f                  # Files only"
    echo "  $0 -d                  # Database only"
    echo "  $0 -k 60               # Keep backups for 60 days"
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -f|--files-only)
            BACKUP_DATABASE=false
            shift
            ;;
        -d|--database-only)
            BACKUP_FILES=false
            shift
            ;;
        -k|--keep)
            KEEP_DAYS="$2"
            shift 2
            ;;
        -h|--help)
            show_usage
            exit 0
            ;;
        *)
            print_error "Unknown option: $1"
            show_usage
            exit 1
            ;;
    esac
done

# Check if WordPress is installed
if [ ! -f "wp-config.php" ]; then
    print_error "WordPress not found! Run this script from WordPress root directory."
    exit 1
fi

echo "========================================="
echo "WordPress Backup Script"
echo "========================================="
echo ""
print_info "Starting backup at: $(date)"
echo ""

# Create backup directory
if [ ! -d "$BACKUP_DIR" ]; then
    mkdir -p "$BACKUP_DIR"
    print_info "Created backup directory: $BACKUP_DIR"
fi

# Database backup
if [ "$BACKUP_DATABASE" = true ]; then
    echo ""
    print_info "=== Database Backup ==="
    echo ""

    # Extract database credentials from wp-config.php
    DB_NAME=$(grep "DB_NAME" wp-config.php | cut -d "'" -f 4)
    DB_USER=$(grep "DB_USER" wp-config.php | cut -d "'" -f 4)
    DB_PASSWORD=$(grep "DB_PASSWORD" wp-config.php | cut -d "'" -f 4)
    DB_HOST=$(grep "DB_HOST" wp-config.php | cut -d "'" -f 4)

    if [ -z "$DB_NAME" ]; then
        print_error "Could not extract database credentials from wp-config.php"
        exit 1
    fi

    print_info "Database: $DB_NAME"
    print_info "Host: $DB_HOST"

    # Create database backup
    DB_BACKUP_FILE="$BACKUP_DIR/database_${DATE}.sql"

    print_info "Creating database dump..."
    if mysqldump -h "$DB_HOST" -u "$DB_USER" -p"$DB_PASSWORD" "$DB_NAME" > "$DB_BACKUP_FILE" 2>/dev/null; then
        print_success "Database dumped: $DB_BACKUP_FILE"

        # Compress database backup
        print_info "Compressing database backup..."
        gzip "$DB_BACKUP_FILE"
        DB_BACKUP_FILE="${DB_BACKUP_FILE}.gz"
        print_success "Compressed: $DB_BACKUP_FILE"

        # Get file size
        DB_SIZE=$(du -h "$DB_BACKUP_FILE" | cut -f1)
        print_success "Database backup size: $DB_SIZE"
    else
        print_error "Failed to create database backup"
        print_warning "Please check your database credentials and permissions"
        exit 1
    fi
fi

# Files backup
if [ "$BACKUP_FILES" = true ]; then
    echo ""
    print_info "=== Files Backup ==="
    echo ""

    FILES_BACKUP_FILE="$BACKUP_DIR/files_${DATE}.tar.gz"

    # Files to backup
    print_info "Backing up WordPress files..."
    print_info "This may take a while for large sites..."

    # Create list of files to exclude
    EXCLUDE_LIST=(
        "--exclude=.git"
        "--exclude=$BACKUP_DIR"
        "--exclude=wp-content/cache/*"
        "--exclude=wp-content/upgrade/*"
        "--exclude=wp-content/backup*"
        "--exclude=*.log"
        "--exclude=error_log"
        "--exclude=debug.log"
        "--exclude=node_modules"
        "--exclude=.DS_Store"
        "--exclude=.htaccess.bak"
    )

    # Create tar.gz archive
    if tar czf "$FILES_BACKUP_FILE" "${EXCLUDE_LIST[@]}" \
        wp-content/ \
        wp-config.php \
        .htaccess 2>/dev/null || tar czf "$FILES_BACKUP_FILE" "${EXCLUDE_LIST[@]}" \
        wp-content/ \
        wp-config.php 2>/dev/null; then

        print_success "Files archived: $FILES_BACKUP_FILE"

        # Get file size
        FILES_SIZE=$(du -h "$FILES_BACKUP_FILE" | cut -f1)
        print_success "Files backup size: $FILES_SIZE"
    else
        print_error "Failed to create files backup"
        exit 1
    fi
fi

# Create backup manifest
echo ""
print_info "=== Creating Backup Manifest ==="
echo ""

MANIFEST_FILE="$BACKUP_DIR/manifest_${DATE}.txt"

cat > "$MANIFEST_FILE" << EOF
WordPress Backup Manifest
========================

Date: $(date)
Hostname: $(hostname)

Backup Contents:
EOF

if [ "$BACKUP_DATABASE" = true ]; then
    echo "- Database: $DB_BACKUP_FILE ($DB_SIZE)" >> "$MANIFEST_FILE"
fi

if [ "$BACKUP_FILES" = true ]; then
    echo "- Files: $FILES_BACKUP_FILE ($FILES_SIZE)" >> "$MANIFEST_FILE"
fi

cat >> "$MANIFEST_FILE" << EOF

WordPress Version: $(grep "wp_version =" wp-includes/version.php | cut -d "'" -f 2 2>/dev/null || echo "Unknown")

Database Information:
- Name: $DB_NAME
- Host: $DB_HOST

Notes:
- To restore database: gunzip -c database_*.sql.gz | mysql -u USER -p DATABASE
- To restore files: tar xzf files_*.tar.gz
- Always test backups before relying on them!

Backup created by: $0
EOF

print_success "Manifest created: $MANIFEST_FILE"

# Cleanup old backups
echo ""
print_info "=== Cleanup Old Backups ==="
echo ""

print_info "Removing backups older than $KEEP_DAYS days..."

DELETED_COUNT=0

# Find and delete old backups
while IFS= read -r -d '' file; do
    rm "$file"
    DELETED_COUNT=$((DELETED_COUNT + 1))
done < <(find "$BACKUP_DIR" -type f \( -name "database_*.sql.gz" -o -name "files_*.tar.gz" -o -name "manifest_*.txt" \) -mtime +$KEEP_DAYS -print0 2>/dev/null)

if [ $DELETED_COUNT -gt 0 ]; then
    print_success "Deleted $DELETED_COUNT old backup file(s)"
else
    print_info "No old backups to delete"
fi

# Summary
echo ""
echo "========================================="
echo "Backup Summary"
echo "========================================="
echo ""

if [ "$BACKUP_DATABASE" = true ]; then
    echo "Database: ✓ Backed up ($DB_SIZE)"
fi

if [ "$BACKUP_FILES" = true ]; then
    echo "Files: ✓ Backed up ($FILES_SIZE)"
fi

echo ""
print_info "Backup location: $BACKUP_DIR/"
print_info "Retention period: $KEEP_DAYS days"
echo ""

# Count total backups
TOTAL_BACKUPS=$(find "$BACKUP_DIR" -name "database_*.sql.gz" | wc -l)
print_info "Total database backups: $TOTAL_BACKUPS"

TOTAL_FILES=$(find "$BACKUP_DIR" -name "files_*.tar.gz" | wc -l)
print_info "Total files backups: $TOTAL_FILES"

# Calculate total backup size
TOTAL_SIZE=$(du -sh "$BACKUP_DIR" | cut -f1)
print_info "Total backup directory size: $TOTAL_SIZE"

echo ""
print_success "Backup completed successfully!"
echo ""

# Recommendations
print_warning "Recommendations:"
echo "  • Store backups off-site (Google Drive, Dropbox, S3, etc.)"
echo "  • Test restore procedure regularly"
echo "  • Verify backup integrity"
echo "  • Consider encrypting backups"
echo "  • Set up automated backups with cron"
echo ""

print_info "Crontab example (daily at 2 AM):"
echo "  0 2 * * * cd $(pwd) && ./scripts/backup.sh >/dev/null 2>&1"
echo ""

print_info "Finished at: $(date)"
echo ""
