#!/bin/bash

##############################################################################
# WordPress Database Optimization Script
# For The Open Website Forum Project
#
# This script optimizes WordPress database for better performance
#
# Usage: ./optimize-db.sh [options]
#   Options:
#     -r, --revisions NUM  Keep only N post revisions (default: 5)
#     -s, --skip-cleanup   Skip cleanup, only optimize tables
#     -b, --backup-first   Create backup before optimization
#
# Recommended: Run weekly via cron
##############################################################################

set -e  # Exit on error

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

# Configuration
KEEP_REVISIONS=5
SKIP_CLEANUP=false
BACKUP_FIRST=false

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
    echo "  -r, --revisions NUM    Keep only N post revisions (default: 5)"
    echo "  -s, --skip-cleanup     Skip cleanup, only optimize tables"
    echo "  -b, --backup-first     Create backup before optimization"
    echo "  -h, --help             Show this help message"
    echo ""
    echo "Examples:"
    echo "  $0                     # Full optimization"
    echo "  $0 -r 3                # Keep only 3 revisions"
    echo "  $0 -b                  # Backup before optimizing"
    echo "  $0 -s                  # Skip cleanup, optimize only"
}

# Parse command line arguments
while [[ $# -gt 0 ]]; do
    case $1 in
        -r|--revisions)
            KEEP_REVISIONS="$2"
            shift 2
            ;;
        -s|--skip-cleanup)
            SKIP_CLEANUP=true
            shift
            ;;
        -b|--backup-first)
            BACKUP_FIRST=true
            shift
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
echo "WordPress Database Optimization"
echo "========================================="
echo ""
print_info "Starting optimization at: $(date)"
echo ""

# Extract database credentials
DB_NAME=$(grep "DB_NAME" wp-config.php | cut -d "'" -f 4)
DB_USER=$(grep "DB_USER" wp-config.php | cut -d "'" -f 4)
DB_PASSWORD=$(grep "DB_PASSWORD" wp-config.php | cut -d "'" -f 4)
DB_HOST=$(grep "DB_HOST" wp-config.php | cut -d "'" -f 4)
DB_PREFIX=$(grep "table_prefix" wp-config.php | cut -d "'" -f 2)

if [ -z "$DB_NAME" ]; then
    print_error "Could not extract database credentials from wp-config.php"
    exit 1
fi

print_info "Database: $DB_NAME"
print_info "Table prefix: $DB_PREFIX"
echo ""

# MySQL command helper
mysql_cmd() {
    mysql -h "$DB_HOST" -u "$DB_USER" -p"$DB_PASSWORD" "$DB_NAME" -e "$1" 2>/dev/null
}

# Backup first if requested
if [ "$BACKUP_FIRST" = true ]; then
    echo ""
    print_info "=== Creating Backup ==="
    echo ""

    if [ -f "scripts/backup.sh" ]; then
        print_info "Running backup script..."
        ./scripts/backup.sh -d
        print_success "Backup created"
    else
        print_warning "Backup script not found, creating quick backup..."
        mkdir -p backups
        BACKUP_FILE="backups/pre-optimization_$(date +%Y%m%d_%H%M%S).sql.gz"
        mysqldump -h "$DB_HOST" -u "$DB_USER" -p"$DB_PASSWORD" "$DB_NAME" | gzip > "$BACKUP_FILE"
        print_success "Backup created: $BACKUP_FILE"
    fi
    echo ""
fi

# Database size before optimization
echo ""
print_info "=== Database Size Analysis ==="
echo ""

SIZE_BEFORE=$(mysql_cmd "SELECT ROUND(SUM(data_length + index_length) / 1024 / 1024, 2) AS 'Size (MB)' FROM information_schema.TABLES WHERE table_schema = '$DB_NAME';" | tail -n 1)
print_info "Current database size: ${SIZE_BEFORE} MB"
echo ""

if [ "$SKIP_CLEANUP" = false ]; then
    # Delete old post revisions
    echo ""
    print_info "=== Cleaning Post Revisions ==="
    echo ""

    print_info "Keeping only $KEEP_REVISIONS recent revisions per post..."

    # Count revisions before
    REVISIONS_BEFORE=$(mysql_cmd "SELECT COUNT(*) FROM ${DB_PREFIX}posts WHERE post_type = 'revision';" | tail -n 1)
    print_info "Total revisions: $REVISIONS_BEFORE"

    # Delete old revisions (keep only N latest)
    mysql_cmd "DELETE FROM ${DB_PREFIX}posts WHERE post_type = 'revision' AND ID NOT IN (
        SELECT ID FROM (
            SELECT p1.ID FROM ${DB_PREFIX}posts p1
            WHERE p1.post_type = 'revision'
            ORDER BY p1.post_modified DESC
            LIMIT $KEEP_REVISIONS
        ) AS keep_revisions
    );" 2>/dev/null || print_warning "No revisions to delete or error occurred"

    # Count after
    REVISIONS_AFTER=$(mysql_cmd "SELECT COUNT(*) FROM ${DB_PREFIX}posts WHERE post_type = 'revision';" | tail -n 1)
    DELETED_REVISIONS=$((REVISIONS_BEFORE - REVISIONS_AFTER))

    if [ $DELETED_REVISIONS -gt 0 ]; then
        print_success "Deleted $DELETED_REVISIONS old revisions"
    else
        print_info "No revisions to delete"
    fi

    # Delete auto-drafts
    echo ""
    print_info "=== Cleaning Auto-Drafts ==="
    echo ""

    AUTODRAFTS=$(mysql_cmd "SELECT COUNT(*) FROM ${DB_PREFIX}posts WHERE post_status = 'auto-draft';" | tail -n 1)
    print_info "Auto-drafts found: $AUTODRAFTS"

    if [ "$AUTODRAFTS" -gt 0 ]; then
        mysql_cmd "DELETE FROM ${DB_PREFIX}posts WHERE post_status = 'auto-draft';"
        print_success "Deleted $AUTODRAFTS auto-drafts"
    else
        print_info "No auto-drafts to delete"
    fi

    # Delete trashed posts
    echo ""
    print_info "=== Cleaning Trash ==="
    echo ""

    TRASHED=$(mysql_cmd "SELECT COUNT(*) FROM ${DB_PREFIX}posts WHERE post_status = 'trash';" | tail -n 1)
    print_info "Trashed posts found: $TRASHED"

    if [ "$TRASHED" -gt 0 ]; then
        mysql_cmd "DELETE FROM ${DB_PREFIX}posts WHERE post_status = 'trash';"
        print_success "Deleted $TRASHED trashed posts"
    else
        print_info "No trashed posts"
    fi

    # Delete orphaned post metadata
    echo ""
    print_info "=== Cleaning Orphaned Metadata ==="
    echo ""

    ORPHANED_META=$(mysql_cmd "SELECT COUNT(*) FROM ${DB_PREFIX}postmeta pm LEFT JOIN ${DB_PREFIX}posts p ON pm.post_id = p.ID WHERE p.ID IS NULL;" | tail -n 1)
    print_info "Orphaned postmeta entries: $ORPHANED_META"

    if [ "$ORPHANED_META" -gt 0 ]; then
        mysql_cmd "DELETE pm FROM ${DB_PREFIX}postmeta pm LEFT JOIN ${DB_PREFIX}posts p ON pm.post_id = p.ID WHERE p.ID IS NULL;"
        print_success "Deleted $ORPHANED_META orphaned postmeta entries"
    else
        print_info "No orphaned postmeta"
    fi

    # Delete orphaned comment metadata
    ORPHANED_COMMENT_META=$(mysql_cmd "SELECT COUNT(*) FROM ${DB_PREFIX}commentmeta cm LEFT JOIN ${DB_PREFIX}comments c ON cm.comment_id = c.comment_ID WHERE c.comment_ID IS NULL;" | tail -n 1)
    print_info "Orphaned commentmeta entries: $ORPHANED_COMMENT_META"

    if [ "$ORPHANED_COMMENT_META" -gt 0 ]; then
        mysql_cmd "DELETE cm FROM ${DB_PREFIX}commentmeta cm LEFT JOIN ${DB_PREFIX}comments c ON cm.comment_id = c.comment_ID WHERE c.comment_ID IS NULL;"
        print_success "Deleted $ORPHANED_COMMENT_META orphaned commentmeta entries"
    else
        print_info "No orphaned commentmeta"
    fi

    # Delete spam comments
    echo ""
    print_info "=== Cleaning Spam Comments ==="
    echo ""

    SPAM_COMMENTS=$(mysql_cmd "SELECT COUNT(*) FROM ${DB_PREFIX}comments WHERE comment_approved = 'spam';" | tail -n 1)
    print_info "Spam comments found: $SPAM_COMMENTS"

    if [ "$SPAM_COMMENTS" -gt 0 ]; then
        mysql_cmd "DELETE FROM ${DB_PREFIX}comments WHERE comment_approved = 'spam';"
        print_success "Deleted $SPAM_COMMENTS spam comments"
    else
        print_info "No spam comments"
    fi

    # Delete expired transients
    echo ""
    print_info "=== Cleaning Expired Transients ==="
    echo ""

    EXPIRED_TRANSIENTS=$(mysql_cmd "SELECT COUNT(*) FROM ${DB_PREFIX}options WHERE option_name LIKE '_transient_timeout_%' AND option_value < UNIX_TIMESTAMP();" | tail -n 1)
    print_info "Expired transients found: $EXPIRED_TRANSIENTS"

    if [ "$EXPIRED_TRANSIENTS" -gt 0 ]; then
        mysql_cmd "DELETE FROM ${DB_PREFIX}options WHERE option_name LIKE '_transient_timeout_%' AND option_value < UNIX_TIMESTAMP();"
        mysql_cmd "DELETE FROM ${DB_PREFIX}options WHERE option_name LIKE '_transient_%' AND option_name NOT IN (SELECT CONCAT('_transient_', SUBSTRING(option_name, 20)) FROM ${DB_PREFIX}options WHERE option_name LIKE '_transient_timeout_%');"
        print_success "Deleted expired transients"
    else
        print_info "No expired transients"
    fi
fi

# Optimize tables
echo ""
print_info "=== Optimizing Database Tables ==="
echo ""

print_info "Getting list of tables..."
TABLES=$(mysql_cmd "SHOW TABLES;" | tail -n +2)

TABLE_COUNT=0
for TABLE in $TABLES; do
    print_info "Optimizing table: $TABLE"
    mysql_cmd "OPTIMIZE TABLE $TABLE;" > /dev/null 2>&1
    TABLE_COUNT=$((TABLE_COUNT + 1))
done

print_success "Optimized $TABLE_COUNT tables"

# Analyze tables
echo ""
print_info "=== Analyzing Tables ==="
echo ""

for TABLE in $TABLES; do
    print_info "Analyzing table: $TABLE"
    mysql_cmd "ANALYZE TABLE $TABLE;" > /dev/null 2>&1
done

print_success "Analyzed $TABLE_COUNT tables"

# Database size after optimization
echo ""
print_info "=== Final Database Size ==="
echo ""

SIZE_AFTER=$(mysql_cmd "SELECT ROUND(SUM(data_length + index_length) / 1024 / 1024, 2) AS 'Size (MB)' FROM information_schema.TABLES WHERE table_schema = '$DB_NAME';" | tail -n 1)
print_info "Database size after optimization: ${SIZE_AFTER} MB"

# Calculate savings
SAVED=$(echo "$SIZE_BEFORE - $SIZE_AFTER" | bc)
PERCENT_SAVED=$(echo "scale=2; ($SAVED / $SIZE_BEFORE) * 100" | bc 2>/dev/null || echo "0")

if (( $(echo "$SAVED > 0" | bc -l) )); then
    print_success "Space saved: ${SAVED} MB (${PERCENT_SAVED}%)"
else
    print_info "No space saved (database already optimized)"
fi

# Summary
echo ""
echo "========================================="
echo "Optimization Summary"
echo "========================================="
echo ""

if [ "$SKIP_CLEANUP" = false ]; then
    echo "Cleanup:"
    echo "  • Post revisions deleted: $DELETED_REVISIONS"
    echo "  • Auto-drafts deleted: $AUTODRAFTS"
    echo "  • Trashed posts deleted: $TRASHED"
    echo "  • Orphaned postmeta deleted: $ORPHANED_META"
    echo "  • Orphaned commentmeta deleted: $ORPHANED_COMMENT_META"
    echo "  • Spam comments deleted: $SPAM_COMMENTS"
    echo "  • Expired transients cleaned"
    echo ""
fi

echo "Database:"
echo "  • Tables optimized: $TABLE_COUNT"
echo "  • Tables analyzed: $TABLE_COUNT"
echo "  • Size before: ${SIZE_BEFORE} MB"
echo "  • Size after: ${SIZE_AFTER} MB"
if (( $(echo "$SAVED > 0" | bc -l) )); then
    echo "  • Space saved: ${SAVED} MB (${PERCENT_SAVED}%)"
fi

echo ""
print_success "Database optimization completed!"
echo ""

print_info "Recommendations:"
echo "  • Run this script weekly for best results"
echo "  • Monitor database growth over time"
echo "  • Keep regular backups before optimization"
echo "  • Consider using a caching plugin"
echo ""

print_info "Crontab example (weekly on Sunday at 3 AM):"
echo "  0 3 * * 0 cd $(pwd) && ./scripts/optimize-db.sh -b >/dev/null 2>&1"
echo ""

print_info "Finished at: $(date)"
echo ""
