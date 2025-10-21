<?php
/**
 * WordPress Enhanced Configuration File
 * For The Open Website Forum Project
 *
 * This is an enhanced wp-config.php template with security and performance improvements.
 *
 * INSTALLATION INSTRUCTIONS:
 * 1. Copy this file to your WordPress root directory
 * 2. Rename it to wp-config.php
 * 3. Fill in your database credentials
 * 4. Generate new security keys from: https://api.wordpress.org/secret-key/1.1/salt/
 * 5. Adjust settings as needed for your environment
 *
 * @package WordPress
 * @subpackage The_Open_Website
 */

// ==============================================================================
// DATABASE SETTINGS
// ==============================================================================

/** Database name */
define( 'DB_NAME', 'database_name_here' );

/** Database username */
define( 'DB_USER', 'username_here' );

/** Database password */
define( 'DB_PASSWORD', 'password_here' );

/** Database hostname */
define( 'DB_HOST', 'localhost' );

/** Database charset - DO NOT CHANGE unless you know what you're doing */
define( 'DB_CHARSET', 'utf8mb4' );

/** Database collation type - leave blank for default */
define( 'DB_COLLATE', 'utf8mb4_unicode_ci' );

/**
 * Database table prefix
 * You can have multiple installations in one database if you give each
 * a unique prefix. Only numbers, letters, and underscores please!
 *
 * SECURITY TIP: Change from 'wp_' to something unique to make automated
 * attacks harder
 */
$table_prefix = 'wp_';

// ==============================================================================
// AUTHENTICATION UNIQUE KEYS AND SALTS
// ==============================================================================

/**
 * Authentication Unique Keys and Salts.
 *
 * IMPORTANT: Generate new keys from https://api.wordpress.org/secret-key/1.1/salt/
 * You can change these at any point to invalidate all existing cookies.
 * This will force all users to have to log in again.
 */
define( 'AUTH_KEY',         'put your unique phrase here' );
define( 'SECURE_AUTH_KEY',  'put your unique phrase here' );
define( 'LOGGED_IN_KEY',    'put your unique phrase here' );
define( 'NONCE_KEY',        'put your unique phrase here' );
define( 'AUTH_SALT',        'put your unique phrase here' );
define( 'SECURE_AUTH_SALT', 'put your unique phrase here' );
define( 'LOGGED_IN_SALT',   'put your unique phrase here' );
define( 'NONCE_SALT',       'put your unique phrase here' );

// ==============================================================================
// SECURITY SETTINGS
// ==============================================================================

/**
 * Disable file editing from WordPress admin
 *
 * This prevents users from editing plugin and theme files through the dashboard.
 * STRONGLY RECOMMENDED for security.
 */
define( 'DISALLOW_FILE_EDIT', true );

/**
 * Disable file modifications (plugin/theme install/update)
 *
 * Uncomment to disable all file modifications through the dashboard.
 * Use this on production if you manage updates through other means.
 */
// define( 'DISALLOW_FILE_MODS', true );

/**
 * Force SSL for admin and login pages
 *
 * IMPORTANT: Enable only after SSL is configured on your server
 */
// define( 'FORCE_SSL_ADMIN', true );

/**
 * Cookie security settings
 */
define( 'COOKIE_DOMAIN', '' ); // Leave empty for automatic detection
define( 'COOKIEHASH', md5( 'your-unique-phrase-here' ) );

/**
 * Disable XML-RPC
 *
 * Uncomment to disable XML-RPC (reduces attack surface)
 * Note: This will break pingbacks and some mobile apps
 */
// add_filter( 'xmlrpc_enabled', '__return_false' );

// ==============================================================================
// AUTOMATIC UPDATES
// ==============================================================================

/**
 * Enable automatic core updates
 *
 * Options:
 * - true: Enable all core updates (major, minor, development)
 * - false: Disable all core updates
 * - 'minor': Enable only minor updates
 */
define( 'WP_AUTO_UPDATE_CORE', true );

/**
 * Disable automatic updates for plugins and themes
 *
 * Uncomment to manage updates manually
 */
// add_filter( 'auto_update_plugin', '__return_false' );
// add_filter( 'auto_update_theme', '__return_false' );

// ==============================================================================
// PERFORMANCE SETTINGS
// ==============================================================================

/**
 * Enable object caching
 *
 * Requires object cache plugin (Redis, Memcached, etc.)
 */
define( 'WP_CACHE', true );

/**
 * Memory limits
 *
 * Increase if you experience memory errors
 * wpForo forums can be memory-intensive
 */
define( 'WP_MEMORY_LIMIT', '256M' );
define( 'WP_MAX_MEMORY_LIMIT', '512M' );

/**
 * Post revisions
 *
 * Limit the number of post revisions to save database space
 * Set to false to disable revisions entirely
 */
define( 'WP_POST_REVISIONS', 5 );

/**
 * Autosave interval
 *
 * Set autosave interval in seconds (default: 60)
 */
define( 'AUTOSAVE_INTERVAL', 120 );

/**
 * Trash retention
 *
 * Days to keep items in trash before permanent deletion
 */
define( 'EMPTY_TRASH_DAYS', 30 );

/**
 * Media trash
 *
 * Enable trash for media files (default: false)
 */
define( 'MEDIA_TRASH', true );

// ==============================================================================
// DEBUGGING SETTINGS
// ==============================================================================

/**
 * Enable WP_DEBUG mode
 *
 * For development/testing only! NEVER enable on production!
 *
 * This enables:
 * - Display of PHP errors
 * - WordPress debug messages
 * - Database query logging
 */
define( 'WP_DEBUG', false );

/**
 * Debug logging to file
 *
 * If WP_DEBUG is true, errors will be saved to wp-content/debug.log
 */
define( 'WP_DEBUG_LOG', false );

/**
 * Display debug messages
 *
 * If false, debug messages are logged but not displayed
 * Set to false on production even if WP_DEBUG is true
 */
define( 'WP_DEBUG_DISPLAY', false );

/**
 * Script debugging
 *
 * Use non-minified versions of core CSS and JavaScript files
 * Useful for development
 */
define( 'SCRIPT_DEBUG', false );

/**
 * Save database queries
 *
 * For performance testing - saves all DB queries to array
 */
define( 'SAVEQUERIES', false );

// ==============================================================================
// CUSTOM PATHS AND URLS
// ==============================================================================

/**
 * WordPress directory
 *
 * Uncomment and adjust if WordPress is in a subdirectory
 */
// define( 'WP_SITEURL', 'https://example.com/wordpress' );
// define( 'WP_HOME', 'https://example.com' );

/**
 * Custom content directory
 *
 * Uncomment to move wp-content to a custom location
 */
// define( 'WP_CONTENT_DIR', dirname(__FILE__) . '/content' );
// define( 'WP_CONTENT_URL', 'https://example.com/content' );

/**
 * Custom plugin directory
 *
 * Uncomment to move plugins to a custom location
 */
// define( 'WP_PLUGIN_DIR', dirname(__FILE__) . '/content/plugins' );
// define( 'WP_PLUGIN_URL', 'https://example.com/content/plugins' );

/**
 * Uploads directory
 *
 * Custom uploads directory (relative to wp-content)
 */
// define( 'UPLOADS', 'uploads' );

// ==============================================================================
// CRON SETTINGS
// ==============================================================================

/**
 * Disable WP-Cron
 *
 * Uncomment to disable WordPress internal cron
 * Then set up a real cron job: */5 * * * * wget -q -O - https://example.com/wp-cron.php
 * This improves performance on busy sites
 */
// define( 'DISABLE_WP_CRON', true );

/**
 * Alternate WP Cron
 *
 * Use alternative cron method for shared hosting
 */
// define( 'ALTERNATE_WP_CRON', true );

// ==============================================================================
// MULTISITE SETTINGS
// ==============================================================================

/**
 * Enable WordPress Multisite
 *
 * Uncomment only if setting up a multisite network
 */
// define( 'WP_ALLOW_MULTISITE', true );

// After multisite setup, additional constants will be added here

// ==============================================================================
// ADVANCED SETTINGS
// ==============================================================================

/**
 * Compression
 *
 * Enable GZIP compression for better performance
 */
define( 'COMPRESS_CSS', true );
define( 'COMPRESS_SCRIPTS', true );
define( 'CONCATENATE_SCRIPTS', false ); // May cause issues with some themes/plugins

/**
 * Default theme
 *
 * Set a default theme to fall back to
 */
define( 'WP_DEFAULT_THEME', 'twentytwentyfour' );

/**
 * Image editing
 *
 * Choose image editor: GD or Imagick
 */
// define( 'WP_IMAGE_EDITOR', 'WP_Image_Editor_GD' );

/**
 * FTP/SSH credentials
 *
 * For automatic updates over FTP/SSH
 */
// define( 'FTP_HOST', 'ftp.example.com' );
// define( 'FTP_USER', 'username' );
// define( 'FTP_PASS', 'password' );
// define( 'FTP_SSL', false );

/**
 * Proxy server
 *
 * If your server is behind a proxy
 */
// define( 'WP_PROXY_HOST', '192.168.1.1' );
// define( 'WP_PROXY_PORT', '8080' );
// define( 'WP_PROXY_USERNAME', 'username' );
// define( 'WP_PROXY_PASSWORD', 'password' );

/**
 * Custom user and usermeta tables
 *
 * For shared user tables across multiple WordPress installations
 */
// define( 'CUSTOM_USER_TABLE', $table_prefix.'my_users' );
// define( 'CUSTOM_USER_META_TABLE', $table_prefix.'my_usermeta' );

// ==============================================================================
// WPFORO SPECIFIC SETTINGS
// ==============================================================================

/**
 * wpForo optimizations
 *
 * These settings improve wpForo performance
 */

// Increase PHP execution time for large forums
@ini_set( 'max_execution_time', '300' );

// Increase upload size for forum attachments
@ini_set( 'upload_max_filesize', '10M' );
@ini_set( 'post_max_size', '10M' );

// ==============================================================================
// ENVIRONMENT-SPECIFIC SETTINGS
// ==============================================================================

/**
 * Development environment
 *
 * Uncomment for development
 */
/*
define( 'WP_DEBUG', true );
define( 'WP_DEBUG_LOG', true );
define( 'WP_DEBUG_DISPLAY', true );
define( 'SCRIPT_DEBUG', true );
define( 'SAVEQUERIES', true );
*/

/**
 * Staging environment
 *
 * Uncomment for staging
 */
/*
define( 'WP_DEBUG', true );
define( 'WP_DEBUG_LOG', true );
define( 'WP_DEBUG_DISPLAY', false );
define( 'DISALLOW_FILE_MODS', true );
*/

/**
 * Production environment
 *
 * Recommended for production (most are already set above)
 */
/*
define( 'WP_DEBUG', false );
define( 'WP_DEBUG_LOG', false );
define( 'WP_DEBUG_DISPLAY', false );
define( 'DISALLOW_FILE_EDIT', true );
define( 'FORCE_SSL_ADMIN', true );
*/

// ==============================================================================
// CUSTOM SETTINGS
// ==============================================================================

/**
 * Add your custom settings below
 *
 * For plugin-specific constants, API keys, etc.
 */



/* That's all, stop editing! Happy publishing. */

/** Absolute path to the WordPress directory. */
if ( ! defined( 'ABSPATH' ) ) {
    define( 'ABSPATH', __DIR__ . '/' );
}

/** Sets up WordPress vars and included files. */
require_once ABSPATH . 'wp-settings.php';
