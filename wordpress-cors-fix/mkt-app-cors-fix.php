<?php
/**
 * Plugin Name: MKT App CORS Fix
 * Description: Cho phép MKT App đăng bài từ Flutter Web (localhost)
 * Version: 1.0
 */

// Thêm CORS headers cho tất cả REST API requests
add_action('rest_api_init', function() {
    remove_filter('rest_pre_serve_request', 'rest_send_cors_headers');
    add_filter('rest_pre_serve_request', function($value) {
        $origin = get_http_origin();
        // Cho phép localhost và các domain cụ thể
        $allowed_origins = [
            'http://localhost:8080',
            'http://localhost:3000',
            'https://thuvienkienthuc.com',
        ];
        if (in_array($origin, $allowed_origins) || strpos($origin, 'localhost') !== false) {
            header('Access-Control-Allow-Origin: ' . $origin);
        } else {
            header('Access-Control-Allow-Origin: *');
        }
        header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS, PATCH');
        header('Access-Control-Allow-Headers: Authorization, Content-Type, Content-Disposition, X-WP-Nonce');
        header('Access-Control-Allow-Credentials: true');
        header('Access-Control-Max-Age: 86400');
        return $value;
    });
}, 15);

// Xử lý OPTIONS preflight request
add_action('init', function() {
    if ($_SERVER['REQUEST_METHOD'] === 'OPTIONS') {
        $origin = isset($_SERVER['HTTP_ORIGIN']) ? $_SERVER['HTTP_ORIGIN'] : '*';
        header('Access-Control-Allow-Origin: ' . $origin);
        header('Access-Control-Allow-Methods: GET, POST, PUT, DELETE, OPTIONS, PATCH');
        header('Access-Control-Allow-Headers: Authorization, Content-Type, Content-Disposition, X-WP-Nonce');
        header('Access-Control-Allow-Credentials: true');
        header('Access-Control-Max-Age: 86400');
        header('Content-Length: 0');
        header('Content-Type: text/plain');
        status_header(200);
        exit();
    }
}, 1);
