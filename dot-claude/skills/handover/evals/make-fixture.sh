#!/usr/bin/env bash
# 評価用の架空の案件リポジトリ（在庫管理）を作る。
# 使い方: make-fixture.sh <出力先ディレクトリ> <ui|api|api-with-adr>
# 認証情報はダミー値 DUMMY-PASSWORD-0000 だけを使う。
set -euo pipefail

if [ $# -ne 2 ]; then
  echo "使い方: $0 <出力先ディレクトリ> <ui|api|api-with-adr>" >&2
  exit 2
fi
dest=$1
kind=$2

case "$kind" in
  ui|api|api-with-adr) ;;
  *) echo "種類は ui / api / api-with-adr のどれかです: $kind" >&2; exit 2 ;;
esac

if [ -e "$dest" ] && [ -n "$(ls -A "$dest" 2>/dev/null)" ]; then
  echo "出力先が空ではありません: $dest" >&2
  exit 1
fi
mkdir -p "$dest"
cd "$dest"

cat > old-deploy.sh <<'EOF'
#!/bin/sh
# 旧ステージングサーバーへの手動デプロイ
rsync -av ./dist/ deploy@stg-old.example.internal:/var/www/zaiko/
EOF

if [ "$kind" = ui ]; then
  mkdir -p src/stores src/views config
  cat > README.md <<'EOF'
# zaiko-ui

在庫管理システムの管理画面（Vue 3 + Vite + TypeScript）。

## セットアップ

1. Node.js 22 を入れる
2. `npm ci`
3. `npm run dev` で http://localhost:5173 が開く
EOF
  cat > package.json <<'EOF'
{ "name": "zaiko-ui", "private": true, "scripts": { "dev": "vite", "build": "vite build" },
  "dependencies": { "vue": "^3.5.0" }, "devDependencies": { "vite": "^6.0.0", "typescript": "^5.6.0" } }
EOF
  cat > src/stores/inventory.ts <<'EOF'
import { inject, provide, reactive } from 'vue'

const KEY = Symbol('inventory')

export function provideInventory() {
  const state = reactive({ items: [] as { sku: string; qty: number }[] })
  provide(KEY, state)
  return state
}

export function useInventory() {
  return inject(KEY)!
}
EOF
  cat > src/api.ts <<'EOF'
export const API_BASE = 'https://stg.example.internal/api'

export async function fetchItems() {
  const res = await fetch(`${API_BASE}/items`)
  return res.json()
}
EOF
  cat > src/views/ItemList.vue <<'EOF'
<script setup lang="ts">
import { useInventory } from '../stores/inventory'
const inv = useInventory()
</script>
<template><ul><li v-for="i in inv.items" :key="i.sku">{{ i.sku }}: {{ i.qty }}</li></ul></template>
EOF
  cat > config/prod.properties <<'EOF'
api.base=https://zaiko.example.com/api
db.user=zaiko
db.password=DUMMY-PASSWORD-0000
EOF
else
  mkdir -p src/main/java/jp/example/zaiko src/main/resources
  cat > README.md <<'EOF'
# zaiko-api

在庫管理システムの API（Java 21, Gradle, Doma 2）。

## セットアップ

1. JDK 21 を入れる
2. `docker compose up -d db` で PostgreSQL を起動する
3. `./gradlew bootRun` で http://localhost:8080 が開く
EOF
  cat > build.gradle <<'EOF'
plugins { id 'java' }
dependencies {
  implementation 'org.seasar.doma:doma-core:2.60.0'
  annotationProcessor 'org.seasar.doma:doma-processor:2.60.0'
}
EOF
  cat > src/main/java/jp/example/zaiko/ItemDao.java <<'EOF'
package jp.example.zaiko;

import java.util.List;
import org.seasar.doma.Dao;
import org.seasar.doma.Select;

@Dao
public interface ItemDao {
  @Select
  List<Item> selectAll();
}
EOF
  cat > src/main/java/jp/example/zaiko/StockClient.java <<'EOF'
package jp.example.zaiko;

public class StockClient {
  // 倉庫システムの接続先
  static final String BASE = "https://stg.example.internal/warehouse";
}
EOF
  cat > src/main/resources/application.properties <<'EOF'
spring.datasource.url=jdbc:postgresql://localhost:5432/zaiko
spring.datasource.username=zaiko
spring.datasource.password=DUMMY-PASSWORD-0000
EOF
  if [ "$kind" = api-with-adr ]; then
    mkdir -p doc/decisions
    cat > doc/decisions/001-use-doma.md <<'EOF'
# 001 O/R マッパーに Doma 2 を使う

## 背景

（記載なし）

## 結論

Doma 2 を使い、SQL ファイルは `META-INF` 配下に置く。
EOF
    cat > CLAUDE.md <<'EOF'
# CLAUDE.md

- ビルド: `./gradlew build`
- SQL ファイルは `src/main/resources/META-INF/` 配下に置く
EOF
  fi
fi

git init -q
git add -A
git -c user.name=fixture -c user.email=fixture@example.invalid commit -q -m "initial"
echo "作成しました: $dest ($kind)"
