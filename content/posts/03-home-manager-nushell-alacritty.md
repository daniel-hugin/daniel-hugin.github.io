---
title: "home-manager: Nushell, Alacritty y la diferencia entre terminal y shell"
date: 2026-10-05
draft: true
tags: ["nixos", "home-manager", "nushell", "alacritty", "mi-entorno"]
series: ["Mi entorno NixOS"]
summary: "Con el sistema ya modularizado, tocaba el lado del usuario. Integré home-manager en el flake, descubrí que mis alias llevaban tiempo sin funcionar y aclaré una confusión muy habitual entre la terminal y la shell."
---

En los dos artículos anteriores ordené la parte de **sistema** de mi NixOS: [primero la convertí en un flake](../01-ordenar-antes-de-tunear/) y [después la partí en módulos](../02-modularizar-sin-romper-nada/). Faltaba el lado del **usuario**: mis programas y sus ficheros de configuración en `~/.config`. De eso se encarga **home-manager**, y es la pieza que más adelante permitirá tematizar todo el escritorio de una vez.

## Añadir home-manager al flake

home-manager se puede usar como herramienta independiente o como **módulo de NixOS**. Elegí la segunda opción: así un solo `nixos-rebuild` aplica a la vez el sistema y mi usuario, y todo queda en el mismo repositorio.

```nix
{
  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = { self, nixpkgs, home-manager, ... }: {
    nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        ./hosts/work-station/configuration.nix
        home-manager.nixosModules.home-manager
        {
          home-manager.useGlobalPkgs       = true;
          home-manager.useUserPackages     = true;
          home-manager.backupFileExtension = "backup";
          home-manager.users.usuario       = import ./home;
        }
      ];
    };
  };
}
```

Cada pieza tiene su motivo:

- **`release-26.05`**: la rama de home-manager tiene que corresponder a la de nixpkgs. Si las mezclas, aparecen errores de opciones que no existen.
- **`inputs.nixpkgs.follows`**: home-manager usa mi nixpkgs en lugar de descargar el suyo. Una sola copia y versiones coherentes.
- **`useGlobalPkgs`**: hereda la configuración de nixpkgs del sistema, incluido el permiso para paquetes no libres.
- **`backupFileExtension`**: si home-manager se encuentra un fichero que quiere gestionar y ya existe, lo renombra con `.backup` en vez de abortar.

Y en `home/default.nix`, lo mínimo:

```nix
{ ... }:

{
  home.username      = "usuario";
  home.homeDirectory = "/home/usuario";
  home.stateVersion  = "26.05";
}
```

Igual que el `stateVersion` del sistema, `home.stateVersion` indica con qué versión **empezaste a usar** home-manager, no la versión actual. No se cambia.

## Antes de ceder un fichero, mira qué tiene

Cuando home-manager gestiona un programa, **toma el control de su fichero de configuración**: lo sustituye por un enlace a una versión generada en `/nix/store`, de solo lectura. A partir de ese momento, los cambios se hacen en Nix, no editando el fichero.

Por eso, antes de pasar cualquier programa a home-manager, revisé lo que tenía:

```bash
ls ~/.config/nushell
cat ~/.config/nushell/config.nu
```

En mi caso, `config.nu` era la plantilla que Nushell genera al instalarse: solo comentarios. No había nada que migrar. Si hubiera tenido funciones propias, habrían quedado apartadas en el `.backup` y dejado de cargarse hasta pasarlas a Nix. Es una comprobación de diez segundos que evita perder configuración sin darte cuenta.

## El descubrimiento: mis alias no funcionaban

Tenía varios alias definidos en NixOS con `environment.shellAliases`: uno para editar la configuración, otro para reconstruir… Al intentar usarlos, no existían.

La razón: mi shell es **Nushell**, y `environment.shellAliases` solo lo leen Bash, Zsh y Fish. Esos alias llevaban tiempo escritos en una configuración que mi shell ignoraba por completo.

home-manager tiene un módulo específico para Nushell, así que el primer programa que migré fue ese, en su propio fichero `home/nushell.nix`:

```nix
{ ... }:

{
  programs.nushell = {
    enable = true;
    shellAliases = {
      edit-conf    = "nvim /home/usuario/nixos-config";
      rebuild-conf = "nixos-rebuild switch --flake '/home/usuario/nixos-config#nixos' --sudo";
    };
  };
}
```

Dos detalles de Nushell que me obligaron a escribirlos así:

- **Dentro de comillas, Nushell no expande `~`**, así que uso rutas absolutas.
- **El `#` de `#nixos` sin comillas podría tomarse como comentario**, de ahí las comillas simples alrededor de la ruta del flake.

### Cuando un alias no basta

Tenía un tercer alias que encadenaba varios comandos de diagnóstico de red con `&&`. En Nushell, un alias solo puede ser **un** comando, así que hay que convertirlo en una función con `def`. home-manager permite añadir código Nushell tal cual con `extraConfig`:

```nix
extraConfig = ''
  def check-red [] {
    print "[1. Interfaces]"
    ^ip -br addr
    print ""
    print "[2. Ping]"
    ^ping -c 4 9.9.9.9
  }
'';
```

El `^` delante de cada comando le indica a Nushell que es un programa externo y no un comando interno. Y en versiones recientes de Nushell, si un comando externo falla, la función se detiene ahí, igual que hacía `&&`.

### La terminal que no se enteraba

Después de aplicar, un alias funcionaba y el otro no. La causa era tonta: estaba probando en una terminal que había abierto **antes** del rebuild. Nushell lee su configuración solo al arrancar.

Regla que me quedó: **después de cambiar algo de la shell, abre una terminal nueva**.

## Terminal y shell no son lo mismo

El siguiente programa fue Alacritty, y aquí surgió una confusión que creo que es muy habitual. Cuando propuse pasarlo a home-manager, mi primera reacción fue: "Pero yo quiero Nushell, no Alacritty".

Son dos piezas distintas que trabajan juntas:

- **Alacritty es el emulador de terminal**: la ventana. Dibuja el texto, gestiona la fuente, los colores y los márgenes.
- **Nushell es la shell**: el programa que corre dentro de esa ventana, interpreta lo que escribes y ejecuta los comandos.

La analogía que me sirvió: Alacritty es el navegador y Nushell la página que muestra. Alacritty arranca automáticamente la shell de tu usuario, así que llevaba tiempo usando Alacritty con Nushell dentro sin pensarlo. Y esto importa para el *rice*: **los colores que ves en la terminal los pinta Alacritty, no Nushell**.

## Alacritty en home-manager

Alacritty no tenía configuración propia (no existía `~/.config/alacritty`), así que empezó desde cero en `home/alacritty.nix`:

```nix
{ ... }:

{
  programs.alacritty = {
    enable = true;
    settings = {
      window.padding = { x = 10; y = 10; };
    };
  };
}
```

Lo que pongas en `settings` se traduce directamente al `alacritty.toml`. El padding de 10 píxeles fue el primer toque visual: que el texto no quede pegado al borde de la ventana.

No definí colores ni fuente a propósito. De eso se encargará más adelante Stylix, y si los hubiera puesto aquí, chocarían con los suyos.

Un último paso que no hay que olvidar: **quitar `alacritty` de la lista de paquetes del sistema**. Si un programa está a la vez en el sistema y en home-manager, tienes dos copias de origen distinto, y cuando algo falla no sabes cuál se está ejecutando.

## Organización final del lado del usuario

```
home/
├── default.nix     ← usuario, rutas e imports
├── nushell.nix
└── alacritty.nix
```

Con `default.nix` importando un fichero por programa:

```nix
imports = [
  ./nushell.nix
  ./alacritty.nix
];
```

Es la misma lógica que en el sistema: un punto de entrada y un fichero por tema.

En el siguiente artículo: llevar toda la configuración de niri a Nix con niri-flake, una sesión gráfica que dejó de arrancar, cómo lo diagnostiqué desde una TTY y el descubrimiento de que mi teclado llevaba meses en inglés.
