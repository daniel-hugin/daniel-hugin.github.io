---
title: "Modularizar sin romper nada (o casi)"
date: 2026-10-05
draft: true
tags: ["nixos", "flakes", "modulos", "mi-entorno"]
series: ["Mi entorno NixOS"]
summary: "Partí un configuration.nix de 300 líneas en módulos temáticos sin cambiar el sistema. Por el camino, un borrado de más estuvo a punto de dejar mi portátil sin arrancar, y una comprobación de un segundo lo evitó."
---

En el [artículo anterior](../01-ordenar-antes-de-tunear/) convertí mi configuración de NixOS en un flake sin cambiar nada del sistema. El siguiente paso era atacar el verdadero problema: un único `configuration.nix` de casi 300 líneas donde convivían el arranque, la red, el escritorio, la virtualización y una larga lista de paquetes.

El objetivo de esta fase era, otra vez, deliberadamente aburrido: **reorganizar el código sin cambiar el sistema resultante**. Y el método, el mismo de siempre: un cambio pequeño, compilar sin activar y comparar con `nix store diff-closures`. Si solo estás moviendo código de sitio, esa comparación tiene que salir **vacía**.

## La estructura objetivo

```
nixos-config/
├── flake.nix
├── hosts/
│   └── work-station/
│       ├── configuration.nix          ← solo lo propio de esta máquina
│       └── hardware-configuration.nix
├── modules/                           ← sistema, un fichero por tema
│   ├── audio.nix
│   ├── boot.nix
│   ├── desktop.nix
│   ├── locale.nix
│   ├── network.nix
│   ├── nix.nix
│   ├── packages.nix
│   ├── users.nix
│   └── virtualisation.nix
└── home/                              ← home-manager, un fichero por programa
    └── default.nix
```

La lógica de la separación es la parte importante:

- **`hosts/`** contiene lo que solo vale para *esta* máquina: el dispositivo cifrado con su identificador, la configuración de discos, el nombre de la máquina.
- **`modules/`** contiene lo que reutilizaría tal cual en otro equipo: cómo quiero el audio, la red o el escritorio.
- **`home/`** contiene lo que pertenece a mi usuario y no al sistema.

Si algún día añado otra máquina, solo tengo que crear otro directorio en `hosts/` e importar los módulos que necesite.

## Primero mover, después trocear

Antes de partir nada, moví los ficheros a su nueva ubicación **sin tocar su contenido**:

```bash
mkdir -p hosts/work-station home
git mv configuration.nix hardware-configuration.nix hosts/work-station/
git mv home.nix home/default.nix
```

Uso `git mv` en lugar de `mv` para que git registre el movimiento y conserve el historial de cada fichero. Después solo hubo que actualizar las rutas en `flake.nix`.

¿Por qué hacerlo en dos fases? Porque si algo falla, sé exactamente qué lo ha causado: en esta fase, solo puede ser un problema de rutas.

### Las erratas y cómo leer un error de Nix

En este paso y los siguientes cometí la misma errata varias veces: `works-station`, `virtualisatin.nix`, `moudles/`… Cada vez, Nix respondía con un bloque de error de veinte líneas que asusta bastante:

```
error:
       … while calling the 'seq' builtin
         at «github:NixOS/nixpkgs/...»/lib/modules.nix:402:18:
       ...
       error: Path 'moudles/desktop.nix' does not exist in Git repository
```

Todo lo de arriba es la traza interna de cómo Nix evaluaba los módulos. **La línea útil casi siempre es la última que empieza por `error:`**. Leer solo esa me ahorró mucho tiempo.

Y para evitar erratas en rutas, Neovim tiene autocompletado de ficheros: en modo inserción, escribe el principio de la ruta y pulsa **Ctrl+X** seguido de **Ctrl+F**. Te propone los ficheros que existen de verdad.

## Anatomía de un módulo

Empecé por el audio, el bloque más autocontenido:

```nix
{ ... }:

{
  services.pipewire = {
    enable       = true;
    alsa.enable  = true;
    pulse.enable = true;
  };
}
```

Un módulo de NixOS es una función que recibe argumentos y devuelve opciones. NixOS **fusiona** todos los módulos importados en una sola configuración, así que da igual en qué fichero esté cada opción. Para que el host lo cargue, basta con importarlo:

```nix
imports = [
  ./hardware-configuration.nix
  ../../modules/audio.nix
];
```

Cuando un módulo necesita algo de fuera, lo pide en sus argumentos. Por ejemplo, el del escritorio usa `pkgs` para referirse a paquetes y `config` para leer otras opciones, así que empieza con `{ config, pkgs, ... }:`.

Tras extraer el audio, el `diff-closures` salió **completamente vacío**. Esa salida vacía fue mi prueba en cada uno de los módulos siguientes.

## El susto: un borrado de más

El módulo de arranque tenía un matiz. Parte del bloque `BOOT` era genérico (el gestor de arranque GRUB con EFI) y parte era específico de mi máquina: el dispositivo **LUKS** que descifra el disco al arrancar. Lo genérico iba al módulo; lo específico, se quedaba en el host.

Al borrar las líneas de GRUB del host, borré de más. Compilé, y esta vez el `diff-closures` no salió vacío:

```
cryptsetup: -581.4 KiB
initrd-linux: -265.0 KiB
system: -13.5 KiB
```

`cryptsetup` es la herramienta que descifra el disco durante el arranque, y estaba desapareciendo del *initrd*, el pequeño sistema que se carga antes de montar la partición principal. Si hubiera aplicado esa configuración, en el siguiente reinicio el sistema no habría podido desbloquear el disco y **no habría arrancado**.

No llegué a aplicarla. Con `git diff` vi exactamente qué había borrado:

```bash
git diff hosts/work-station/configuration.nix
```

Ahí estaba el bloque `boot.initrd.luks.devices` entero, marcado con `-`. Lo restauré, volví a compilar y el `diff-closures` salió vacío.

Es el momento más útil de toda la serie, porque demuestra para qué sirve el método. **Un error que habría dejado el portátil sin arrancar se detectó antes de aplicarlo, sin ningún coste.** Desde entonces añadí un paso fijo antes de compilar: revisar `git diff` para ver qué entra y qué sale en cada cambio.

(Aun así, NixOS tiene red de seguridad: si hubiera aplicado la configuración rota, habría podido arrancar una generación anterior desde el menú de GRUB. Pero mejor no necesitarla.)

## Lo que descubrí al trocear

Separar la configuración por temas sacó a la luz cosas que en el fichero monolítico pasaban desapercibidas:

- **Paquetes duplicados.** `grim` aparecía dos veces en la lista, y `docker` estaba como paquete aunque ya lo instalaba `virtualisation.docker.enable`.
- **Un servicio que no pintaba nada.** Tenía activado `spice-vdagentd`, que es el agente que se ejecuta *dentro* de una máquina virtual. Mi portátil es el anfitrión, no la VM.
- **Alias muertos.** Había definido alias en `environment.shellAliases`, pero mi shell es Nushell, que no lee esa opción. Llevaban tiempo sin funcionar.
- **Una opción definida dos veces.** La configuración PAM de la pantalla de bloqueo estaba en dos ficheros. NixOS fusiona sin protestar dos definiciones idénticas, así que nunca había dado error.
- **Una línea redundante.** `boot.kernelModules = [ "kvm-intel" ]` ya lo escribía el instalador en `hardware-configuration.nix`.

## Limpiar en un paso aparte

Todo eso lo eliminé en un paso **separado** de la modularización. Es una regla que mantuve en todo el proceso: no mezclar cambios neutros (mover código) con cambios reales (quitar cosas). Así cada `diff-closures` tiene una expectativa clara:

- En los pasos neutros, **vacío**.
- En la limpieza, **exactamente lo previsto**: desaparece el agente de la VM y cambian ligeramente los ficheros de `/etc`. Nada más.

Cuando el resultado coincide con la predicción, aplicas tranquilo. Cuando aparece algo que no esperabas, paras y miras.

## El resultado

El `configuration.nix` del host pasó de casi 300 líneas mezcladas a lo que de verdad es propio de la máquina: el dispositivo cifrado, el sistema de archivos, el nombre del equipo y la versión de instalación. Todo lo demás vive en nueve módulos temáticos que puedo leer, cambiar y reutilizar por separado.

Y el sistema en marcha era exactamente el mismo que al empezar, solo que más limpio.

En el siguiente artículo: el lado del usuario con home-manager, empezando por Nushell y Alacritty, y una confusión muy habitual entre la terminal y la shell.
