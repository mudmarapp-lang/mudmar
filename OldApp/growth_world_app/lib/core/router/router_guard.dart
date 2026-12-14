import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../di/auth_state_provider.dart';
import '../providers/app_mode_provider.dart';

class RouterGuard {
  static FutureOr<String?> redirect(BuildContext context, GoRouterState state, AuthState authState, AppMode appMode) {
    if (authState.isLoading) {
      // Don't redirect while loading
      return null;
    }

    final user = authState.user;
    final bool isAuthenticated = user != null;
    final bool isOwner = user?.role == 'owner' || user?.role == 'admin' || user?.role == 'super_admin';
    final bool isAdmin = user?.role == 'admin' || user?.role == 'super_admin';
    
    final isAuthRoute = state.matchedLocation == '/login' || 
                        state.matchedLocation == '/register' ||
                        state.matchedLocation == '/forgot-password' ||
                        state.matchedLocation == '/register/verify' ||
                        state.matchedLocation == '/register/account-type';
                        
    final isOwnerRoute = state.matchedLocation.startsWith('/owner');
    final isAdminRoute = state.matchedLocation.startsWith('/admin');
    final isProtectedRoute = state.matchedLocation.startsWith('/account') || 
                             state.matchedLocation.contains('/checkout');
    final isUserRootRoute = state.matchedLocation == '/';

    // 1. If user is NOT authenticated and tries to access a protected route
    if (!isAuthenticated && (isProtectedRoute || isOwnerRoute || isAdminRoute)) {
      return '/login';
    }

    // 2. If user IS authenticated and tries to access login/register
    if (isAuthenticated && isAuthRoute) {
      if (appMode == AppMode.admin && isAdmin) return '/admin';
      if (appMode == AppMode.owner && isOwner) return '/owner';
      return '/';
    }

    // 3. Prevent access to owner routes if not owner
    if (isAuthenticated && !isOwner && isOwnerRoute) {
      return '/'; 
    }

    // Prevent access to admin routes if not admin
    if (isAuthenticated && !isAdmin && isAdminRoute) {
      return '/';
    }

    // 4. Force mode switching paths
    if (isAuthenticated) {
      if (appMode == AppMode.owner && !isOwnerRoute && !isAuthRoute && state.matchedLocation != '/owner/listings/new') {
        if (isOwner && (isUserRootRoute || state.matchedLocation == '/memberships' || state.matchedLocation == '/compare' || isAdminRoute)) {
           return '/owner';
        }
      }
      
      if (appMode == AppMode.admin && !isAdminRoute && !isAuthRoute) {
        if (isAdmin && (isUserRootRoute || state.matchedLocation == '/memberships' || state.matchedLocation == '/compare' || isOwnerRoute)) {
          return '/admin';
        }
      }
      
      if (appMode == AppMode.user && (isOwnerRoute || isAdminRoute)) {
        return '/';
      }
    }

    // Return null to proceed with the route
    return null;
  }
}
