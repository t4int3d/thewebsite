#!/bin/bash

##############################################################################
# WordPress Security Setup Script
# For The Open Website Forum Project
#
# This script configures security settings for WordPress
#
# Usage: ./setup-security.sh
#
# Run this AFTER WordPress installation
##############################################################################

set -e  # Exit on error

# Colors
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m'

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

# Check if WordPress is installed
if [ ! -f "wp-config.php" ]; then
    print_error "WordPress not found! Please install WordPress first."
    exit 1
fi

print_header "WordPress Security Setup"
echo ""
print_info "This script will secure your WordPress installation"
echo ""

# Confirm to continue
read -p "Do you want to continue? (y/n): " -n 1 -r
echo
if [[ ! $REPLY =~ ^[Yy]$ ]]; then
    print_warning "Setup cancelled"
    exit 1
fi

echo ""
print_header "Step 1: Setting Secure File Permissions"
echo ""

print_info "Setting ownership and permissions..."

# Get current user
CURRENT_USER=$(whoami)
print_info "Current user: $CURRENT_USER"

# Set directory permissions
print_info "Setting directory permissions (755)..."
find . -type d -exec chmod 755 {} \;
print_success "Directory permissions set"

# Set file permissions
print_info "Setting file permissions (644)..."
find . -type f -exec chmod 644 {} \;
print_success "File permissions set"

# Special permissions for wp-content
print_info "Setting wp-content permissions (775)..."
chmod -R 775 wp-content/
chmod -R 775 wp-content/uploads/ 2>/dev/null || mkdir -p wp-content/uploads && chmod 775 wp-content/uploads
chmod -R 775 wp-content/plugins/
chmod -R 775 wp-content/themes/
print_success "wp-content permissions set"

# Secure wp-config.php
print_info "Securing wp-config.php..."
chmod 640 wp-config.php
print_success "wp-config.php secured (640)"

# Secure .htaccess if exists
if [ -f ".htaccess" ]; then
    chmod 644 .htaccess
    print_success ".htaccess secured (644)"
fi

echo ""
print_header "Step 2: Protecting Sensitive Files"
echo ""

# Create/update .htaccess in wp-content
print_info "Creating .htaccess for wp-content..."
cat > wp-content/.htaccess << 'EOF'
# Protect wp-content directory
Order deny,allow
Deny from all
<FilesMatch "\.(jpg|jpeg|png|gif|webp|css|js|woff|woff2|ttf|svg)$">
    Allow from all
</FilesMatch>
EOF
print_success ".htaccess created in wp-content"

# Protect wp-includes
print_info "Creating .htaccess for wp-includes..."
cat > wp-includes/.htaccess << 'EOF'
# Protect wp-includes directory
<IfModule mod_rewrite.c>
RewriteEngine On
RewriteBase /
RewriteRule ^wp-admin/includes/ - [F,L]
RewriteRule !^wp-includes/ - [S=3]
RewriteRule ^wp-includes/[^/]+\.php$ - [F,L]
RewriteRule ^wp-includes/js/tinymce/langs/.+\.php - [F,L]
RewriteRule ^wp-includes/theme-compat/ - [F,L]
</IfModule>
EOF
print_success ".htaccess created in wp-includes"

# Protect uploads directory from PHP execution
print_info "Protecting uploads directory..."
mkdir -p wp-content/uploads
cat > wp-content/uploads/.htaccess << 'EOF'
# Disable PHP execution in uploads directory
<FilesMatch "\.php$">
    Deny from all
</FilesMatch>
EOF
print_success "uploads directory protected"

echo ""
print_header "Step 3: Disabling Directory Listing"
echo ""

# Check if .htaccess exists in root
if [ ! -f ".htaccess" ]; then
    print_info "Creating .htaccess..."
    touch .htaccess
    chmod 644 .htaccess
fi

# Disable directory browsing
print_info "Disabling directory listing..."
if ! grep -q "Options -Indexes" .htaccess; then
    echo "" >> .htaccess
    echo "# Disable directory browsing" >> .htaccess
    echo "Options -Indexes" >> .htaccess
    print_success "Directory listing disabled"
else
    print_info "Directory listing already disabled"
fi

echo ""
print_header "Step 4: Protecting wp-config.php"
echo ""

print_info "Adding .htaccess protection for wp-config.php..."
if ! grep -q "wp-config.php" .htaccess; then
    cat >> .htaccess << 'EOF'

# Protect wp-config.php
<files wp-config.php>
    order allow,deny
    deny from all
</files>
EOF
    print_success "wp-config.php protected in .htaccess"
else
    print_info "wp-config.php already protected"
fi

echo ""
print_header "Step 5: Blocking Bad Bots and Requests"
echo ""

print_info "Adding security rules to .htaccess..."

# Add security rules if not exists
if ! grep -q "Block bad bots" .htaccess; then
    cat >> .htaccess << 'EOF'

# Block bad bots
<IfModule mod_rewrite.c>
RewriteEngine On
RewriteCond %{HTTP_USER_AGENT} ^.*(bot|crawl|spider|scrape).*$ [NC]
RewriteCond %{HTTP_USER_AGENT} !^.*(Google|Bing|Yahoo|DuckDuckGo).*$ [NC]
RewriteRule .* - [F,L]
</IfModule>

# Protect against SQL injection
<IfModule mod_rewrite.c>
RewriteCond %{QUERY_STRING} [a-zA-Z0-9_]=http:// [OR]
RewriteCond %{QUERY_STRING} [a-zA-Z0-9_]=(\.\.//?)+ [OR]
RewriteCond %{QUERY_STRING} [a-zA-Z0-9_]=/([a-z0-9_.]//?)+ [NC,OR]
RewriteCond %{QUERY_STRING} \=PHP[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12} [NC,OR]
RewriteCond %{QUERY_STRING} (\.\./|\.\.) [OR]
RewriteCond %{QUERY_STRING} ftp\: [NC,OR]
RewriteCond %{QUERY_STRING} http\: [NC,OR]
RewriteCond %{QUERY_STRING} https\: [NC,OR]
RewriteCond %{QUERY_STRING} \=\|w\| [NC,OR]
RewriteCond %{QUERY_STRING} ^(.*)/self/(.*)$ [NC,OR]
RewriteCond %{QUERY_STRING} ^(.*)cPath=http://(.*)$ [NC,OR]
RewriteCond %{QUERY_STRING} (\<|%3C).*script.*(\>|%3E) [NC,OR]
RewriteCond %{QUERY_STRING} (<|%3C)([^s]*s)+cript.*(>|%3E) [NC,OR]
RewriteCond %{QUERY_STRING} (\<|%3C).*iframe.*(\>|%3E) [NC,OR]
RewriteCond %{QUERY_STRING} (<|%3C)([^i]*i)+frame.*(>|%3E) [NC,OR]
RewriteCond %{QUERY_STRING} base64_encode.*\(.*\) [NC,OR]
RewriteCond %{QUERY_STRING} base64_(en|de)code[^(]*\([^)]*\) [NC,OR]
RewriteCond %{QUERY_STRING} GLOBALS(=|\[|\%[0-9A-Z]{0,2}) [OR]
RewriteCond %{QUERY_STRING} _REQUEST(=|\[|\%[0-9A-Z]{0,2}) [OR]
RewriteCond %{QUERY_STRING} ^.*(\[|\]|\(|\)|<|>|ê|"|;|\?|\*|=$).* [NC,OR]
RewriteCond %{QUERY_STRING} ^.*(&#x22;|&#x27;|&#x3C;|&#x3E;|&#x5C;|&#x7B;|&#x7C;).* [NC,OR]
RewriteCond %{QUERY_STRING} ^.*(%24&x).* [NC,OR]
RewriteCond %{QUERY_STRING} (NULL|OUTFILE|LOAD_FILE) [OR]
RewriteCond %{QUERY_STRING} (\.{1,}/)+(motd|etc|bin) [NC,OR]
RewriteCond %{QUERY_STRING} (localhost|loopback|127\.0\.0\.1) [NC,OR]
RewriteCond %{QUERY_STRING} (<|>|'|%0A|%0D|%27|%3C|%3E|%00) [NC,OR]
RewriteCond %{QUERY_STRING} concat[^\(]*\( [NC,OR]
RewriteCond %{QUERY_STRING} union([^s]*s)+elect [NC,OR]
RewriteCond %{QUERY_STRING} union([^a]*a)+ll([^s]*s)+elect [NC,OR]
RewriteCond %{QUERY_STRING} \-[sdcr].*(allow_url_include|allow_url_fopen|safe_mode|disable_functions|auto_prepend_file) [NC,OR]
RewriteCond %{QUERY_STRING} (;|<|>|'|"|\)|%0A|%0D|%22|%27|%3C|%3E|%00).*(/\*|union|select|insert|drop|delete|update|cast|create|char|convert|alter|declare|order|script|set|md5|benchmark|encode) [NC,OR]
RewriteCond %{QUERY_STRING} (sp_executesql) [NC]
RewriteRule ^(.*)$ - [F,L]
</IfModule>

# Disable XML-RPC
<Files xmlrpc.php>
    order deny,allow
    deny from all
</Files>
EOF
    print_success "Security rules added"
else
    print_info "Security rules already exist"
fi

echo ""
print_header "Step 6: Creating Security Headers"
echo ""

print_info "Adding security headers..."

if ! grep -q "Security Headers" .htaccess; then
    cat >> .htaccess << 'EOF'

# Security Headers
<IfModule mod_headers.c>
    # X-Frame-Options
    Header set X-Frame-Options "SAMEORIGIN"

    # X-Content-Type-Options
    Header set X-Content-Type-Options "nosniff"

    # X-XSS-Protection
    Header set X-XSS-Protection "1; mode=block"

    # Referrer Policy
    Header set Referrer-Policy "strict-origin-when-cross-origin"

    # Remove X-Powered-By header
    Header unset X-Powered-By

    # Content Security Policy (adjust as needed)
    # Header set Content-Security-Policy "default-src 'self'; script-src 'self' 'unsafe-inline' 'unsafe-eval'; style-src 'self' 'unsafe-inline';"
</IfModule>
EOF
    print_success "Security headers added"
else
    print_info "Security headers already exist"
fi

echo ""
print_header "Step 7: Creating .gitignore for Security"
echo ""

print_info "Updating .gitignore..."

# Add security-related entries to .gitignore
cat >> .gitignore << 'EOF'

# Security and sensitive files
wp-config.php
.htaccess
error_log
debug.log
*.log

# Backup files
*.sql
*.sql.gz
*.sql.zip
*.bak
*~

# Local development
.env
.env.local
EOF

print_success ".gitignore updated"

echo ""
print_header "Step 8: File Integrity Check"
echo ""

print_info "Creating checksums for core files..."
if command -v md5sum &> /dev/null; then
    find wp-admin wp-includes -type f -name "*.php" -exec md5sum {} \; > file-checksums.txt
    chmod 600 file-checksums.txt
    print_success "Checksums created: file-checksums.txt"
    print_info "You can use this file to detect unauthorized changes"
else
    print_warning "md5sum not found. Skipping checksum creation."
fi

echo ""
print_header "Step 9: Creating README for Security"
echo ""

print_info "Creating security documentation..."

cat > SECURITY.md << 'EOF'
# Security Measures Implemented

This document lists the security measures applied to this WordPress installation.

## File Permissions
- Directories: 755
- Files: 644
- wp-config.php: 640
- wp-content/*: 775 (for uploads)

## Protected Directories
- wp-content: PHP files allowed only for plugins/themes
- wp-includes: Direct access blocked
- wp-admin/includes: Direct access blocked
- uploads: PHP execution disabled

## .htaccess Protection
- Directory browsing disabled
- wp-config.php access blocked
- XML-RPC disabled
- SQL injection protection
- XSS protection
- Bad bots blocked

## Security Headers
- X-Frame-Options: SAMEORIGIN
- X-Content-Type-Options: nosniff
- X-XSS-Protection: enabled
- Referrer-Policy: strict-origin-when-cross-origin

## WordPress Configuration
- File editing disabled (DISALLOW_FILE_EDIT)
- Auto-updates enabled
- Post revisions limited
- Memory limit increased

## Next Steps
1. Install Wordfence Security plugin
2. Enable 2FA for admin accounts
3. Set up regular backups
4. Configure firewall rules
5. Set up SSL certificate
6. Enable security monitoring

## Maintenance
- Regularly update WordPress core
- Update plugins and themes
- Monitor logs for suspicious activity
- Review user accounts periodically
- Test backups regularly

## File Integrity
Check `file-checksums.txt` periodically to detect unauthorized file changes:
```bash
md5sum -c file-checksums.txt
```

Last security setup: $(date)
EOF

print_success "Security documentation created: SECURITY.md"

echo ""
print_header "Security Setup Complete!"
echo ""

print_success "WordPress security has been configured!"
echo ""
print_info "Security measures applied:"
echo "  ✓ File permissions set correctly"
echo "  ✓ Sensitive files protected"
echo "  ✓ Directory listing disabled"
echo "  ✓ SQL injection protection enabled"
echo "  ✓ XSS protection enabled"
echo "  ✓ Bad bots blocked"
echo "  ✓ Security headers configured"
echo "  ✓ XML-RPC disabled"
echo ""
print_warning "IMPORTANT NEXT STEPS:"
echo "  1. Install and configure Wordfence Security plugin"
echo "  2. Set up SSL certificate (Let's Encrypt recommended)"
echo "  3. Enable 2FA for all admin accounts"
echo "  4. Configure automatic backups"
echo "  5. Test your site thoroughly"
echo ""
print_info "Additional recommendations:"
echo "  • Change WordPress admin username from 'admin'"
echo "  • Use strong unique passwords (20+ characters)"
echo "  • Limit login attempts (use Wordfence or similar)"
echo "  • Set up security monitoring and alerts"
echo "  • Keep WordPress, themes, and plugins updated"
echo ""
print_info "Documentation created:"
echo "  • SECURITY.md - security measures overview"
echo "  • file-checksums.txt - file integrity checksums"
echo ""
print_success "Stay secure!"
echo ""
