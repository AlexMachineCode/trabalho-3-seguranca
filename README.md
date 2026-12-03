# Trabalho 3 — Ambiente de Rede com Políticas de Segurança (CIC0201)

Laboratório experimental virtualizado com Docker Compose simulando uma rede corporativa isolada (`10.10.0.0/24`) com cliente interno, firewall/gateway e servidor web, voltado para comparar comunicação insegura e segura, autenticação, integridade de mensagens, filtragem de tráfego e monitoramento.

## Arquitetura da Rede

- **`client` (`10.10.0.10`)**: contêiner cliente usado para realizar requisições HTTP/HTTPS, testar autenticação e validar bloqueios de rede via `curl`.
- **`firewall` (`10.10.0.254`)**: gateway/roteador com `iptables` (`DNAT`, `MASQUERADE` e filtragem `FORWARD`) e `tcpdump` para captura e inspeção de pacotes.
- **`web` (`10.10.0.20`)**: servidor Nginx expondo rota pública (`/`) e rota protegida (`/protegida`) nas portas `80` (HTTP) e `443` (HTTPS/TLS).

## Estrutura de Pastas e Arquivos

- `docker-compose.yml`: define os serviços (`client`, `firewall`, `web`), volumes e a rede virtual isolada do laboratório.
- `certs/`: armazena o certificado digital autoassinado (`server.crt`, `CN=web.local`) e a chave privada (`server.key`) usados no HTTPS.
- `firewall/entrypoint.sh`: script executado na inicialização do firewall para habilitar roteamento, NAT e regras de `iptables`.
- `nginx/default.conf`: configuração dos blocos `server` nas portas `80` e `443`, rotas `/` e `/protegida` e verificação de credencial na rota restrita.
- `nginx/.htpasswd`: arquivo de credenciais associado à área protegida.
- `hmac_teste.py`: script em Python para demonstrar geração e verificação de integridade com HMAC-SHA256 antes e depois de alterar uma mensagem.
- `evidencias_hmac.txt`: registro da execução do teste de integridade com HMAC.
- `evidencias_iptables_filter.txt` e `evidencias_iptables_nat.txt`: registros das tabelas de regras do `iptables`.

## Como Subir e Encerrar o Ambiente

Na raiz do projeto (`~/trab3-seguranca`):

```bash
docker compose up -d
docker compose ps
```

Para encerrar ao final:

```bash
docker compose down
```

---

## Checklist da Apresentação e Demonstração

Roteiro passo a passo para executar em um único terminal durante a demonstração:

### Preparação rápida
- [ ] Conferir se os contêineres estão ativos e garantir que o `tcpdump` está instalado no `firewall`:
  ```bash
  docker compose ps
  docker exec firewall bash -c "command -v tcpdump >/dev/null || (apt-get update && apt-get install -y tcpdump)"
  ```
- [ ] Explicar brevemente a topologia (`client` -> `firewall` -> `web`) e o papel de cada camada.

### Experimento 1 — HTTP vs. HTTPS e Captura de Tráfego (`tcpdump`)
- [ ] Capturar tráfego HTTP na porta `80` em segundo plano, fazer a requisição do cliente e inspecionar os pacotes em texto claro:
  ```bash
  docker exec firewall tcpdump -i any -A -n "tcp and port 80" -c 10 > /tmp/cap80.txt 2>&1 &
  sleep 1
  docker exec client curl -i [http://10.10.0.254/](http://10.10.0.254/)
  sleep 1
  cat /tmp/cap80.txt
  ```
- [ ] Capturar tráfego HTTPS na porta `443` em segundo plano, inspecionar TLS/certificado e ver a captura:
  ```bash
  docker exec firewall tcpdump -i any -n "tcp and port 443" -c 10 > /tmp/cap443.txt 2>&1 &
  sleep 1
  docker exec client curl -k -v [https://10.10.0.254/](https://10.10.0.254/) 2>&1 | grep -E "SSL|TLS|subject:|issuer:|HTTP/"
  sleep 1
  cat /tmp/cap443.txt
  ```
- [ ] Destacar a diferença entre payload visível no HTTP e conexão cifrada + certificado (`CN=web.local`) no HTTPS.

### Experimento 2 — Autenticação na Rota Protegida e Integridade com HMAC
- [ ] Testar `/protegida` sem credencial (`401 Unauthorized`) e com `admin:1234` (`200 OK`) em HTTP e HTTPS:
  ```bash
  docker exec client curl -i [http://10.10.0.254/protegida](http://10.10.0.254/protegida)
  docker exec client curl -i -u admin:1234 [http://10.10.0.254/protegida](http://10.10.0.254/protegida)
  docker exec client curl -k -i [https://10.10.0.254/protegida](https://10.10.0.254/protegida)
  docker exec client curl -k -i -u admin:1234 [https://10.10.0.254/protegida](https://10.10.0.254/protegida)
  ```
- [ ] Rodar a verificação de integridade com HMAC-SHA256 mostrando mensagem íntegra (`True`) e mensagem alterada (`False`):
  ```bash
  python3 hmac_teste.py
  ```
- [ ] Caso queira mostrar um teste avulso direto no terminal sem depender do script:
  ```bash
  python3 -c 'import hmac, hashlib; k=b"chave-secreta-trab3-cic0201"; m=b"teste original"; print(hmac.new(k, m, hashlib.sha256).hexdigest())'
  ```

### Experimento 3 — Regras de Firewall (`iptables`) e Bloqueio de Conexão
- [ ] Exibir as tabelas de regras do firewall:
  ```bash
  docker exec firewall iptables -L -n -v
  docker exec firewall iptables -t nat -L -n -v
  ```
- [ ] Aplicar regra de bloqueio (`DROP`), testar que o `curl` falha com timeout e remover a regra (`-D`) para restaurar o serviço:
  ```bash
  docker exec firewall iptables -I FORWARD -s 10.10.0.10 -p tcp --dport 80 -j DROP
  docker exec client curl --max-time 3 -i [http://10.10.0.254/](http://10.10.0.254/)
  docker exec firewall iptables -D FORWARD -s 10.10.0.10 -p tcp --dport 80 -j DROP
  docker exec client curl -i [http://10.10.0.254/](http://10.10.0.254/)
  ```
