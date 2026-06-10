with open('/badgr_server/apps/issuer/admin.py', 'r') as f:
    content = f.read()
old = '    def prepare_value(self, value):\n        if value is None:\n            return []\n        binary = bin(value)[:1:-1]'
new = '    def prepare_value(self, value):\n        if value is None:\n            return []\n        if isinstance(value, list):\n            return value\n        binary = bin(value)[:1:-1]'
if old in content:
    with open('/badgr_server/apps/issuer/admin.py', 'w') as f:
        f.write(content.replace(old, new))
    print('PARCHE 3 OK')
else:
    print('Parche 3: ya aplicado')
