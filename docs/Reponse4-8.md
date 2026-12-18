## Response aux question en bas de page:

1. Pourquoi `127.0.0.1:7700` et pas `0.0.0.0` ?
Le port n'écoute que sur la VM, donc seul le Nginx de l'hôte (SSL) peut l'atteindre. En `0.0.0.0`, l'app serait joignable directement depuis le réseau, sans SSL.

2. Où sont les données PostgreSQL ? Et `docker compose down -v` ?
Dans le volume Docker nommé `pgdata` (monté sur /var/lib/postgresql/data). `down -v` supprime ce volume donc toute la DB est perdue, et le prochain `up` repart de zéro avec seulement les migrations et le seed.

3. Si on redémarre `api`, le seed recrée-t-il les utilisateurs ?
Non. Le seed se relance à chaque démarrage, mais il est idempotent comme precissé dans la doc du guide et l'dempotence signifie il vérifie si l'utilisateur existe et ne le crée pas si c'est la cas.

4. Pourquoi des migrations plutôt que `synchronize: true` en prod ?
synchronize modifie le schéma automatiquement et peut supprimer des colonnes avec leurs données. Les migrations sont versionnées, relues, jouées une seule fois et réversibles.

5. Pourquoi `.env` n'est pas dans Git, et comment l'app le reçoit ?
Il contient des secrets (mots de passe, JWT_SECRET), donc il est exclu par .gitignore. Docker Compose le lit et transmet ses valeurs au container comme variables d'environnement, que le code lit via process.env.