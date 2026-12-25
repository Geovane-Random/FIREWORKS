# Fireworks

Fireworks e um sorteador visual feito em Flutter. Ele permite carregar uma lista de nomes, sortear vencedores aleatoriamente, acompanhar o historico e comemorar cada resultado com uma animação de fogos.

## Recursos

- Sorteio aleatorio por nome;
- Entrada de nomes em linhas separadas;
- Opcao para remover automaticamente um nome sorteado;
- Historico dos vencedores com destaque para o ultimo sorteado;
- Animacoes de fogos personalizadas;
- Modo configuracao e modo apresentacao/tela cheia;
- Atalho F11 para entrar ou sair da tela cheia;
- Atalho Esc para sair da tela cheia;
- Suporte a Windows, Linux, macOS e web.

## Como usar

1. Cole um nome por linha na area de texto.
2. Clique em **Carregar lista**.
3. Clique em **Sortear**.
4. O vencedor aparece no painel central e o resultado entra no historico.
5. Use F11 para ativar ou desativar a tela cheia.

Se a opcao **Remover vencedor sorteado** estiver ativada, o nome sera retirado da lista depois do sorteio. Ao retirar todos os nomes, o sorteio sera concluido.

## Downloads

A versao publicada e a **v1.0.6**:

- [Fireworks para Linux (.deb)](https://github.com/Geovane-Random/FIREWORKS/releases/download/v1.0.6/fireworks-1.0.0%2B1-linux.deb)
- [Fireworks para Windows (.exe)](https://github.com/Geovane-Random/FIREWORKS/releases/download/v1.0.6/Fireworks-Windows-Setup-1.0.6.exe)
- [Fireworks para macOS (.dmg)](https://github.com/Geovane-Random/FIREWORKS/releases/download/v1.0.6/Fireworks-macOS-1.0.6.dmg)
- [Pagina da release](https://github.com/Geovane-Random/FIREWORKS/releases/tag/v1.0.6)

### Linux

Instale o arquivo `.deb` pelo gerenciador de software ou pelo terminal:

```bash
sudo apt install ./fireworks-1.0.0+1-linux.deb
fireworks
```

O pacote inclui o executavel, as bibliotecas Flutter, o atalho da area de trabalho e o icone do aplicativo.

## Desenvolvimento

Execute os comandos abaixo dentro da pasta `fireworks`.

### Dependencias

```bash
flutter pub get
```

### Executar

```bash
flutter run -d linux
flutter run -d windows
flutter run -d macos
flutter run -d chrome
```

### Testes e analise

```bash
flutter analyze --no-fatal-infos
flutter test
```

### Builds

```bash
flutter build linux --release
flutter build windows --release
flutter build macos --release
flutter build web --release
```

## Empacotamento Linux

O projeto usa `flutter_distributor`:

- `distribute_options.yaml`: define o release `release` e o job `linux-deb`;
- `linux/packaging/deb/make_config.yaml`: define nome, mantenedor, dependencias, categorias e icone;
- `.github/workflows/release.yml`: instala dependencias, gera o `.deb`, valida o pacote e publica os artefatos.

O executavel Linux e compilado para a base x86-64 compativel, evitando que exija recursos x86-64-v3 presentes apenas em CPUs mais recentes.

## Estrutura

```text
lib/
  main.dart                Interface, sorteio e animacoes
  windows_fullscreen.dart  Tela cheia no Windows
linux/
  runner/                  Integracao nativa GTK
  packaging/deb/           Configuracao do pacote Debian
test/
  widget_test.dart         Teste basico de widget
  linux_deb_smoke_test.py  Validacao do .deb e inicializacao em Xvfb
assets/
  fireworks_icon.svg       Icone vetorial original
distribute_options.yaml    Configuracao do flutter_distributor
```
