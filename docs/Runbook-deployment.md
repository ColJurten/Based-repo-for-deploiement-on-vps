# Steps

```bash
#Check the prerequite for the deployment
docker -v 
# docker was not installed so twe need to install it
# I then follow the installation guid here https://docs.docker.com/engine/install/ubuntu/
git -v # this was insatlled so we got this output `git version 2.43.0`
free -h # check the reuslt to see available RAM, here we have 1.5GB so we are fine to rune our deployment compose wich require ~300-500MB 
mkdir -p ~/apps && cd ~/apps # create dedicated app directory
git clone https://github.com/ColJurten/Based-repo-for-deploiement-on-vps.git # clone repo locally 
cp .env.example .env # copy example template env file
vim .env # edit .env file with new vars dedicated to the docker compose boot
sudo docker compose up -d --build # run the compose build and all the containers in compose 
sudo docker compose ps # list running compose container
sudo docker compose logs api # get logs from the running container 'api'
curl -i http://127.0.0.1:7700/auth # running local curl to test response on endpoint
curl -s http://127.0.0.1:7700/categories # test with only respon se content as output
sudo apt-get update
sudo apt-get install -y nginx # Install nginx since the package is not on the machine 
sudo vim /etc/nginx/sites-available/default # added provied 'location' config from documentation
sudo nginx -t && sudo systemctl reload nginx #reload nginx service so it loads the new conf
### From local machine check my browser on dedicated public ip and the /categories endpoint retunr the json body as expected ###
ssh -L 8080:127.0.0.1:8080 -p 2207 ubuntu@141.95.126.70 # Port forward adiner ui on local machine and managed login with the previously generated PG DB credentials on the GUI
```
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