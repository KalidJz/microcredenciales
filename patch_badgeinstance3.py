with open('/badgr_server/apps/issuer/admin.py', 'r') as f:
    content = f.read()
old = '    def has_add_permission(self, request):\n        return False\n\n    def redirect_badgeclass'
new = '    def has_add_permission(self, request):\n        return True\n\n    def redirect_badgeclass'
if old in content:
    with open('/badgr_server/apps/issuer/admin.py', 'w') as f:
        f.write(content.replace(old, new))
    print('PARCHE 4 OK')
else:
    print('Parche 4: ya aplicado')
