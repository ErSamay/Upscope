# /admin/jobs is protected by the AdminUser login in config/routes/admin.rb, not HTTP basic auth (spec 005).
# Set on the module: the engine copies config.mission_control.jobs in before_initialize,
# which runs before this file, so the config form has no effect here.
MissionControl::Jobs.http_basic_auth_enabled = false
