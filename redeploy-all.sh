#!/bin/bash

# Script para re-deploy de TODAS as Lambdas no LocalStack
# Uso: ./redeploy-all.sh

set -e

# Cores para output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
BLUE='\033[0;34m'
NC='\033[0m' # No Color

# Verificar se o LocalStack está rodando
if ! docker ps | grep -q localstack-main; then
    echo -e "${RED}❌ Erro: LocalStack não está rodando${NC}"
    echo -e "${YELLOW}Execute:${NC} docker compose up -d"
    exit 1
fi

echo ""
echo -e "${BLUE}=========================================="
echo "🔄 Re-deploy de TODAS as Lambdas"
echo -e "==========================================${NC}"
echo ""

# Contar lambdas
TOTAL=$(ls -d src/*/ 2>/dev/null | wc -l)
CURRENT=0
SUCCESS=0
FAILED=0

# Iterar sobre todos os diretórios em src/
for lambda_dir in src/*/; do
    CURRENT=$((CURRENT + 1))
    LAMBDA_NUM=$(basename "$lambda_dir")
    LAMBDA_NAME="${LAMBDA_NUM}-lambda"

    echo -e "${BLUE}[$CURRENT/$TOTAL] Lambda $LAMBDA_NUM${NC}"
    echo -e "${YELLOW}━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━━${NC}"

    # Verificar se o index.js existe
    if [ ! -f "${lambda_dir}index.js" ]; then
        echo -e "${RED}   ⚠️  Pulando: index.js não encontrado${NC}"
        FAILED=$((FAILED + 1))
        echo ""
        continue
    fi

    # Criar ZIP temporário com node_modules
    echo -e "   📦 Empacotando..."

    # Criar diretório temporário de build
    BUILD_DIR="/tmp/${LAMBDA_NAME}-build-$(date +%s)"
    rm -rf "$BUILD_DIR"
    mkdir -p "$BUILD_DIR"

    # Copiar arquivos da lambda
    cp -r "$lambda_dir"/* "$BUILD_DIR/"

    # Copiar node_modules se existir no diretório raiz
    if [ -d "./node_modules" ]; then
        cp -r ./node_modules "$BUILD_DIR/" 2>/dev/null
    fi

    # Criar ZIP
    cd "$BUILD_DIR"
    ZIP_FILE="/tmp/${LAMBDA_NAME}-$(date +%s).zip"
    zip -q -r "$ZIP_FILE" .
    cd - > /dev/null

    # Limpar build directory
    rm -rf "$BUILD_DIR"

    # Atualizar Lambda
    echo -e "   🚀 Atualizando..."
    UPDATE_RESULT=$(aws --endpoint-url=http://localhost:4566 lambda update-function-code \
        --function-name "${LAMBDA_NAME}" \
        --zip-file "fileb://${ZIP_FILE}" \
        --query 'CodeSize' \
        --output text 2>&1)

    if [ $? -eq 0 ]; then
        echo -e "${GREEN}   ✅ Atualizada com sucesso! (${UPDATE_RESULT} bytes)${NC}"
        SUCCESS=$((SUCCESS + 1))
    else
        echo -e "${RED}   ❌ Erro ao atualizar${NC}"
        FAILED=$((FAILED + 1))
    fi

    # Limpar arquivo temporário
    rm -f "$ZIP_FILE"

    echo ""
done

# Sumário
echo -e "${BLUE}=========================================="
echo "📊 Resumo"
echo -e "==========================================${NC}"
echo -e "Total:    $TOTAL"
echo -e "${GREEN}Sucesso:  $SUCCESS${NC}"
if [ $FAILED -gt 0 ]; then
    echo -e "${RED}Falhas:   $FAILED${NC}"
else
    echo -e "Falhas:   $FAILED"
fi
echo ""

# Listar todas as lambdas
echo -e "${BLUE}📋 Lambdas no LocalStack:${NC}"
aws --endpoint-url=http://localhost:4566 lambda list-functions \
    --query 'Functions[].{Nome:FunctionName,Runtime:Runtime,CodeSize:CodeSize}' \
    --output table

echo ""
echo -e "${GREEN}✨ Re-deploy concluído!${NC}"
echo ""
