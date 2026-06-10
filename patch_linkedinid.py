with open('/badgr_server/apps/issuer/models.py', 'r') as f:
    content = f.read()
old = 'linkedinId = models.CharField(max_length=255, default=None)'
new = old.replace('default=None', 'default=""')
if old in content:
    with open('/badgr_server/apps/issuer/models.py', 'w') as f:
        f.write(content.replace(old, new))
    print('PARCHE 5 OK')
else:
    print('Parche 5: ya aplicado')
