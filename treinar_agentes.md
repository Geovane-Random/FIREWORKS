# Treinamento para agentes - FIREWORKS

Este documento registra os problemas, diagnosticos e correcoes aprendidos durante o trabalho realizado em 24 e 25 de dezembro de 2026. Deve ser usado como referencia por agentes que alterarem o aplicativo, o empacotamento Linux ou o fluxo de GitHub Actions.

## Objetivo do projeto

O FIREWORKS e um aplicativo Flutter para sorteios com animacoes de fogos.

Comportamentos principais:

- Entrada de nomes em linhas;
- Sorteio aleatorio;
- Remocao opcional dos vencedores;
- Historico dos premiados;
- Animacoes de fogos;
- Tela cheia com F11/Esc;
- Builds para Windows, Linux, macOS e web.

## Estrutura relevante

- `fireworks/lib/main.dart`: interface, sorteio, historico e animacoes;
- `fireworks/lib/windows_fullscreen.dart`: tela cheia no Windows;
- `fireworks/linux/runner/CMakeLists.txt`: configuracao nativa e flags de arquitetura;
- `fireworks/linux/packaging/deb/make_config.yaml`: metadados do pacote `.deb`;
- `fireworks/distribute_options.yaml`: release e jobs do `flutter_distributor`;
- `fireworks/test/linux_deb_smoke_test.py`: teste real do `.deb`;
- `.github/workflows/release.yml`: CI, builds e publicacao;
- `fireworks/assets/fireworks_icon.svg`: fonte vetorial do icone;
- `fireworks/assets/fireworks_icon_256.png`: icone usado pelo empacotador Linux.

## Historico tecnico da sessao

### 1. Empacotamento Linux

O fluxo original criava um `.deb`, mas faltavam protecoes e validacoes.

Correcoes aplicadas:

- Copia completa do bundle Flutter;
- Confirmacao do executavel;
- Confirmacao de `libapp.so`;
- Confirmacao de `libflutter_linux_gtk.so`;
- Validacao do arquivo `.desktop`;
- Uso de `--root-owner-group`;
- Instalacao de `desktop-file-utils`;
- Instalacao de `dpkg-dev` e `fakeroot`;
- Configuracao de `flutter_distributor`.

Licao:

Um `.deb` existente nao prova que o pacote abre. Validar metadados, lancador, bibliotecas e inicializacao.

### 2. PATH do flutter_distributor

O executavel fica em `~/.pub-cache/bin` depois da ativacao global.

Correcao correta dentro do `run`:

```bash
export PATH="$HOME/.pub-cache/bin:/root/.pub-cache/bin:$PATH"
```

Instalacao:

```bash
dart pub global activate flutter_distributor
```

Nao adicionar uma variavel `env: PATH` com expansoes ambigueas quando o valor pode ser resolvido diretamente no shell.

### 3. Sintaxe da limpeza

O CLI aceita uma flag booleana:

```text
--[no-]skip-clean
```

Errado:

```bash
--skip-clean=false
```

Correto para limpar antes do build:

```bash
--no-skip-clean
```

### 4. Configuracao de distribuicao

O projeto precisa de `fireworks/distribute_options.yaml`:

```yaml
output: dist/
releases:
  - name: release
    jobs:
      - name: linux-deb
        package:
          platform: linux
          target: deb
```

Tambem precisa de `fireworks/linux/packaging/deb/make_config.yaml` com nome, mantenedor, prioridade, dependencias, categoria e icone.

### 5. Icone

O SVG foi usado como fonte:

```text
fireworks/assets/fireworks_icon.svg
```

Cores principais:

- amarelo `#F8D22E`;
- vermelho `#DF2B2D`.

Formatos aplicados:

- Android: PNG em `mipmap-*`;
- iOS: AppIcon.appiconset;
- macOS: AppIcon.appiconset;
- Windows: `.ico`;
- Web: favicon e icons;
- Linux: PNG em `usr/share/icons/hicolor/.../apps/fireworks.png`.

O `.desktop` deve ter:

```ini
Icon=fireworks
Exec=fireworks %U
```

### 6. Erro de CPU no Linux

Um `.deb` construido no runner chegou a exigir x86-64-v3. O ambiente real era um i5-3330, que nao suporta esse nivel.

Sintoma:

```text
CPU ISA level is lower than required
```

Status observado:

```text
exit 127
```

Diagnostico:

```bash
readelf -n /caminho/fireworks
ldd /caminho/fireworks
```

Notas esperadas:

```text
x86-64-baseline
x86-64-v2
x86-64-v3
```

Para i5-3330:

- x86-64-v2 e aceitavel;
- x86-64-v3 nao pode ser exigida;
- um teste nao deve rejeitar baseline ou v2.

### 7. Compatibilidade de arquitetura

Forcar a arquitetura no CMake:

```cmake
if(CMAKE_SYSTEM_PROCESSOR MATCHES "x86_64|AMD64")
  target_compile_options(${BINARY_NAME} PRIVATE -march=x86-64)
endif()
```

Fixar o build Linux em Ubuntu 22.04:

```yaml
runs-on: ubuntu-22.04
```

Validar o ELF final com `readelf`; `-march=x86-64` nao substitui a verificacao do binario final.

### 8. Smoke test do `.deb`

O arquivo `fireworks/test/linux_deb_smoke_test.py` extrai o pacote em diretorio temporario e verifica:

- executavel presente;
- permissao de execucao;
- `libapp.so`;
- `libflutter_linux_gtk.so`;
- icone de 256 px;
- `.desktop` valido;
- comando `Exec=fireworks %U`;
- bibliotecas ausentes;
- nivel ISA;
- abertura da janela sob Xvfb.

Pacotes necessarios no Ubuntu:

```bash
sudo apt-get install -y desktop-file-utils xvfb x11-utils xauth
```

Execucao local:

```bash
cd fireworks
python3 test/linux_deb_smoke_test.py /caminho/fireworks.deb
```

## Sequencia correta do job Linux

1. Instalar dependencias nativas;
2. Configurar Flutter;
3. Executar `flutter pub get`;
4. Instalar `flutter_distributor`;
5. Exportar `~/.pub-cache/bin`;
6. Executar o release Linux;
7. Localizar o `.deb`;
8. Executar `dpkg-deb --info`;
9. Executar o smoke test;
10. Fazer upload do artefato.

Comando de empacotamento:

```bash
flutter_distributor release --name=release --jobs=linux-deb --no-skip-clean
```

## Erros comuns

### `desktop-file-validate: command not found`

Instalar `desktop-file-utils`.

### `flutter_distributor: command not found`

Instalar com `dart pub global activate flutter_distributor` e adicionar `~/.pub-cache/bin` ao `PATH`.

### `Missing/incomplete distribute_options.yaml file`

Criar o arquivo na raiz de `fireworks`.

### `No available jobs found in release`

Confirmar que `--jobs=linux-deb` corresponde ao `name` em `distribute_options.yaml`.

### `Flag option "--skip-clean" should not be given a value`

Usar `--no-skip-clean`.

### `.deb` nao abre

Investigar nesta ordem:

1. Arquivo e permissoes;
2. ELF executavel;
3. bibliotecas com `ldd`;
4. RUNPATH;
5. nivel ISA;
6. arquivo `.desktop`;
7. link criado pelo `postinst`;
8. inicializacao real em Xvfb ou desktop.

Scripts gerados pelo distribuidor devem ser idempotentes. Para futura revisao:

```sh
ln -sf /opt/fireworks/fireworks /usr/bin/fireworks
chmod +x /opt/fireworks/fireworks
```

E na remocao:

```sh
rm -f /usr/bin/fireworks
```

## Publicacao

Tags existentes antes da sessao:

- v1.0.0;
- v1.0.1;
- v1.0.2;
- v1.0.3;
- v1.0.4;
- v1.0.5.

Release criada:

- tag `v1.0.6`;
- commit `fcff479a492942151519a1e14ca5a3a87a7f80ab`;
- GitHub Release publicada em 25/12/2026.

Comandos:

```bash
git push origin main
git tag -a v1.0.6 -m "Release v1.0.6"
git push origin v1.0.6
```

Artefatos publicados:

- `.deb` Linux;
- `.exe` Windows;
- `.dmg` macOS.

Link:

<https://github.com/Geovane-Random/FIREWORKS/releases/tag/v1.0.6>

## Convencoes para agentes

- Nao alterar arquivos fora do objetivo;
- Preservar mudancas preexistentes;
- Usar diffs pequenos e verificaveis;
- Validar YAML antes de publicar;
- Validar o `.deb`, nao apenas o comando;
- Testar o binario em Xvfb;
- Confirmar bibliotecas com `ldd`;
- Confirmar ISA com `readelf`;
- Validar `.desktop` com `desktop-file-validate`;
- Mostrar o erro real antes de propor outra tentativa;
- Limpar artefatos temporarios;
- Nao cancelar execucoes sem solicitacao;
- Verificar release e anexos antes de concluir.

## Comandos uteis

```bash
cd ~/Documentos/FIREWORKS
git status
git diff --check
flutter pub get
flutter analyze --no-fatal-infos
flutter test
flutter build linux --release
gh run list --workflow release.yml --limit 5
gh release view v1.0.6
```
