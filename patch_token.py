path = '/badgr_server/apps/mainsite/admin.py'
with open(path, 'a') as f:
    f.write("\n\n# --- PARCHE PARA EVITAR TYPEERROR AL CREAR TOKENS EN ADMIN ---")
    f.write("\ntry:")
    f.write("\n    from oauth2_provider.models import AccessToken")
    f.write("\n    AccessToken.__str__ = lambda self: str(getattr(self, 'token', 'Token Generado'))")
    f.write("\nexcept Exception as e:")
    f.write("\n    pass\n")
print('PARCHE 7 OK (ACCESSTOKEN FIX)')
