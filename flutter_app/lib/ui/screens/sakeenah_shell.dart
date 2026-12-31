      if (!mounted) return;
      final savedLatitude = prefs.getDouble('prayer_latitude');
      final savedLongitude = prefs.getDouble('prayer_longitude');
      final hasValidSavedLocation = savedLatitude != null &&
          savedLongitude != null &&
          savedLatitude.isFinite &&
          savedLongitude.isFinite &&
          savedLatitude >= -90 &&
          savedLatitude <= 90 &&
          savedLongitude >= -180 &&
          savedLongitude <= 180;
      final savedDeviceLocation = prefs.getBool('prayer_device_location') ?? false;
      setState(() {
        _tasbihCount = prefs.getInt('tasbih_count') ?? 0;
        _selectedSurahNumber = prefs.getInt('last_surah') ?? 1;
        _notificationsEnabled = prefs.getBool('notifications_enabled') ?? true;
        if (hasValidSavedLocation) {
          _latitude = savedLatitude;
          _longitude = savedLongitude;
        }
        _isDeviceLocation = savedDeviceLocation && hasValidSavedLocation;
        _locationLabel = _isDeviceLocation
            ? (_isArabic ? 'آخر موقع محفوظ' : 'Last saved location')
            : (prefs.getString('prayer_location_label') ?? _locationLabel);
        _prayerMethodId = prefs.getString('prayer_method_id') ?? _prayerMethodId;
      });
    } catch (_) {}
    await _refreshPermissions(requestNotifications: false);
    if (_locPermGranted) {
      await _refreshLocation(requestPermission: false, showMessage: false);
    }