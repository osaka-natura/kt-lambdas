# 🔄 Re-deploy de Lambdas

Guia para atualizar Lambdas no LocalStack após alterações no código.

## 📋 Métodos Disponíveis

### 1. Re-deploy de uma Lambda específica

Use o script [redeploy.sh](redeploy.sh) para atualizar apenas uma Lambda:

```bash
./redeploy.sh 01
```

**Exemplo de uso:**
```bash
# Você alterou o código em src/01/index.js
./redeploy.sh 01

# Ou para a Lambda 02
./redeploy.sh 02
```

### 2. Re-deploy de TODAS as Lambdas

Use o script [redeploy-all.sh](redeploy-all.sh) para atualizar todas as Lambdas de uma vez:

```bash
./redeploy-all.sh
```

### 3. Comando AWS CLI manual

Se preferir fazer manualmente:

```bash
# 1. Entrar no diretório da Lambda
cd src/01

# 2. Criar ZIP
zip -r /tmp/function.zip .

# 3. Atualizar no LocalStack
aws --endpoint-url=http://localhost:4566 lambda update-function-code \
  --function-name 01-lambda \
  --zip-file fileb:///tmp/function.zip

# 4. Limpar
rm /tmp/function.zip
cd ../..
```

**Nota:** Se você tiver o alias `awslocal` configurado no seu shell, pode usá-lo no terminal, mas os scripts usam o comando completo para compatibilidade.

## 🔍 Verificar se a Lambda foi atualizada

```bash
# Ver informações da Lambda
aws --endpoint-url=http://localhost:4566 lambda get-function-configuration \
  --function-name 01-lambda

# Testar a Lambda
aws --endpoint-url=http://localhost:4566 lambda invoke \
  --function-name 01-lambda \
  --payload '{"test":"data"}' \
  /tmp/output.json && cat /tmp/output.json
```

## 🐛 Troubleshooting

### LocalStack não está rodando
```bash
docker compose up -d
```

### Lambda não existe
Se a Lambda ainda não foi criada, execute o setup inicial:
```bash
# Reiniciar LocalStack para executar scripts de init
docker compose down
docker compose up -d
```

### Ver logs da Lambda
```bash
# Logs em tempo real
aws --endpoint-url=http://localhost:4566 logs tail \
  /aws/lambda/01-lambda --follow

# Últimos logs
aws --endpoint-url=http://localhost:4566 logs tail \
  /aws/lambda/01-lambda --since 5m
```

## 📊 Workflow de Desenvolvimento

1. **Fazer alterações** no código (ex: [src/01/index.js](src/01/index.js))
2. **Re-deploy** com `./redeploy.sh 01`
3. **Testar** a Lambda atualizada
4. **Ver logs** se necessário

## ⚡ Hot Reload (Desenvolvimento Contínuo)

Para desenvolvimento mais ágil, você pode criar um watcher que faz re-deploy automaticamente:

```bash
# Instalar ferramenta de watch (se necessário)
npm install -g nodemon

# Watch para re-deploy automático
nodemon --watch src/01 --exec "./redeploy.sh 01"
```

## 🎯 Dicas

- Use `./redeploy.sh` para mudanças pontuais (mais rápido)
- Use `./redeploy-all.sh` quando alterar múltiplas Lambdas
- Os scripts verificam automaticamente se o LocalStack está rodando
- O código é sempre zipado antes do upload (como na AWS real)
- **O `node_modules` do diretório raiz é automaticamente incluído** no pacote
- Não é necessário reiniciar o Docker para re-deploy

## 📦 Dependências

Os scripts de re-deploy copiam automaticamente o `node_modules` do diretório raiz para cada Lambda, assim como é feito nos scripts de inicialização. Isso significa que:

- Todas as Lambdas compartilham as mesmas dependências do [package.json](package.json) raiz
- Não é necessário ter um `node_modules` separado em cada Lambda
- O tamanho do pacote ZIP aumenta quando há dependências
