#!/bin/bash

##############################################################################
# WordPress Automated Installation Script
# For The Open Website Forum Project
#
# This script automates the installation of WordPress
#
# Usage: ./install-wordpress.sh
#
# IMPORTANT: Run this script from the root directory of your website
##############################################################################

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Functions
print_header() {
    echo -e "${BLUE}========================================${NC}"
    echo -e "${BLUE}$1${NC}"
    echo -e "${BLUE}========================================${NC}"
}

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

# Check if running as root
if [[ $EUID -eq 0 ]]; then
   print_error "This script should NOT be run as root"
   print_info "Run it as your webserver user (e.g., www-data, apache, or your username)"
   exit 1
fi

print_header "WordPress Installation Script"
echo ""
print_info "This script will:"
echo "  1. Download latest WordPress"
echo "  2. Extract files"
echo "  3. Set up wp-config.php"
echo "  4. Set correct permissions"
echo ""

# Confirm to continue
read -p "Do you want to continue? (y/n): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    print_warning "Installation cancelled"
    exit 1
fi

echo ""
print_header "Step 1: Collecting Database Information"
echo ""

# Get database info
print_info "Please provide your database information:"
echo ""

read -p "Database Name: " DB_NAME
read -p "Database User: " DB_USER
read -sp "Database Password: " DB_PASSWORD
echo ""
read -p "Database Host [localhost]: " DB_HOST
DB_HOST=${DB_HOST:-localhost}
read -p "Table Prefix [wp_]: " DB_PREFIX
DB_PREFIX=${DB_PREFIX:-wp_}

echo ""
print_header "Step 2: Downloading WordPress"
echo ""

# Check if wget is available
if ! command -v wget &> /dev/null; then
    print_error "wget is not installed. Trying curl..."
    if ! command -v curl &> /dev/null; then
        print_error "Neither wget nor curl is installed. Please install one of them."
        exit 1
    fi
    USE_CURL=true
fi

# Download WordPress
print_info "Downloading latest WordPress..."
if [ "$USE_CURL" = true ]; then
    curl -O https://wordpress.org/latest.tar.gz
else
    wget https://wordpress.org/latest.tar.gz
fi

if [ $? -eq 0 ]; then
    print_success "WordPress downloaded successfully"
else
    print_error "Failed to download WordPress"
    exit 1
fi

echo ""
print_header "Step 3: Extracting WordPress"
echo ""

# Extract WordPress
print_info "Extracting WordPress files..."
tar -xzf latest.tar.gz

if [ $? -eq 0 ]; then
    print_success "WordPress extracted successfully"
else
    print_error "Failed to extract WordPress"
    exit 1
fi

# Move files to current directory
print_info "Moving WordPress files to current directory..."
cp -r wordpress/* .
cp wordpress/.htaccess . 2>/dev/null || :

print_success "Files moved successfully"

# Clean up
print_info "Cleaning up..."
rm -rf wordpress
rm latest.tar.gz
print_success "Cleanup complete"

echo ""
print_header "Step 4: Creating wp-config.php"
echo ""

# Create wp-config.php
if [ -f "wp-config-sample.php" ]; then
    print_info "Creating wp-config.php from sample..."
    cp wp-config-sample.php wp-config.php

    # Replace database settings
    print_info "Configuring database settings..."

    # For macOS compatibility
    if [[ "$OSTYPE" == "darwin"* ]]; then
        sed -i '' "s/database_name_here/$DB_NAME/" wp-config.php
        sed -i '' "s/username_here/$DB_USER/" wp-config.php
        sed -i '' "s/password_here/$DB_PASSWORD/" wp-config.php
        sed -i '' "s/localhost/$DB_HOST/" wp-config.php
        sed -i '' "s/wp_/$DB_PREFIX/" wp-config.php
    else
        sed -i "s/database_name_here/$DB_NAME/" wp-config.php
        sed -i "s/username_here/$DB_USER/" wp-config.php
        sed -i "s/password_here/$DB_PASSWORD/" wp-config.php
        sed -i "s/localhost/$DB_HOST/" wp-config.php
        sed -i "s/wp_/$DB_PREFIX/" wp-config.php
    fi

    print_success "Database settings configured"

    # Generate and add security keys
    print_info "Generating security keys..."
    SALT=$(curl -s https://api.wordpress.org/secret-key/1.1/salt/)

    # Create temporary file with new config
    awk -v salt="$SALT" '
    /AUTH_KEY/ { print salt; skip=8; next }
    skip > 0 { skip--; next }
    { print }
    ' wp-config.php > wp-config.tmp

    mv wp-config.tmp wp-config.php
    print_success "Security keys generated and added"

    # Add security enhancements
    print_info "Adding security enhancements..."

    # Find the line before "/* That's all, stop editing! */"
    if [[ "$OSTYPE" == "darwin"* ]]; then
        sed -i '' "/That's all, stop editing/i\\
\\
/* Security enhancements */\\
define( 'DISALLOW_FILE_EDIT', true );\\
define( 'WP_AUTO_UPDATE_CORE', true );\\
define( 'WP_POST_REVISIONS', 5 );\\
define( 'WP_MEMORY_LIMIT', '256M' );\\
define( 'EMPTY_TRASH_DAYS', 30 );\\
\\
/* Performance */\\
define( 'WP_CACHE', true );\\
\\
" wp-config.php
    else
        sed -i "/That's all, stop editing/i \\\n/* Security enhancements */\ndefine( 'DISALLOW_FILE_EDIT', true );\ndefine( 'WP_AUTO_UPDATE_CORE', true );\ndefine( 'WP_POST_REVISIONS', 5 );\ndefine( 'WP_MEMORY_LIMIT', '256M' );\ndefine( 'EMPTY_TRASH_DAYS', 30 );\n\n/* Performance */\ndefine( 'WP_CACHE', true );\n" wp-config.php
    fi

    print_success "Security enhancements added"
else
    print_error "wp-config-sample.php not found!"
    exit 1
fi

echo ""
print_header "Step 5: Setting File Permissions"
echo ""

print_info "Setting correct permissions..."

# Set permissions
find . -type d -exec chmod 755 {} \;
find . -type f -exec chmod 644 {} \;

# Special permissions for wp-content
chmod -R 775 wp-content

# Secure wp-config.php
chmod 640 wp-config.php

print_success "Permissions set successfully"

echo ""
print_header "Installation Complete!"
echo ""

print_success "WordPress has been installed successfully!"
echo ""
print_info "Next steps:"
echo "  1. Make sure your database '$DB_NAME' exists"
echo "  2. Open your website in a browser"
echo "  3. Follow the WordPress installation wizard"
echo "  4. Choose language: Russian (Русский)"
echo "  5. Create admin account"
echo ""
print_warning "IMPORTANT:"
echo "  • Choose a STRONG password for admin"
echo "  • Do NOT use 'admin' as username"
echo "  • Save your credentials securely"
echo ""
print_info "After WordPress setup:"
echo "  1. Install wpForo plugin"
echo "  2. Run ./scripts/setup-security.sh"
echo "  3. Follow INSTALLATION.md for next steps"
echo ""
print_success "Happy blogging!"
echo ""
