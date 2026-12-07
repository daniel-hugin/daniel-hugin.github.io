---
title: "Convirtiendo mi NixOS en una estación de trabajo I : Configuración a base de flakes"
date: 2026-10-05
draft: true
tags: ["nixos", "flakes", "home-manager", "mi-entorno"]
series: ["Mi entorno NixOS"]
summary: "Quería darle un aspecto propio a mi escritorio NixOS. Antes tuve que poner orden en la configuración, y el primer paso fue convertirla en un flake sin cambiar absolutamente nada."
---
Llevaba un tiempo con NixOS y niri en el portátil. Después de un tiempo estudiando el sistema me decidií a construir una estación de trabajo adaptada a mis necesidades. Antes de hacer el más mínimo cambio, primero hay que organizar el archivo de configuración que era un frankestein de 300 lineas. Para ello usaré **flakes** y  **home-manager** y separa las cosas en módulos. Esta serie contaré los experimentos que realizo y los problemas con los que me encuentro.

## El punto de partida

Como decía antes, configuración era un único `configuration.nix` de casi 300 líneas: arranque, red, escritorio, virtualización, usuarios y una larga lista de paquetes, todo mezclado. Yo tengo en mente dos objetivos: tematizar y personaliza el sistema, y hacerlo reproducible. Mi pequeño frankesteing choca directamente con estos objetivos, ya que un simple cambio de color implicaría tocar en demasiados sitios a la vez. Para garantizar la reproducibilidad, además, en los archivos de configuración debo de incluir la versión de los paquetes que tengo que instalar. 

## Antes de empezar: flakes y home manager.

**Un flake** es una forma de estructurar una configuración de Nix que declara explícitamente sus dependencias (por ejemplo, qué rama de nixpkgs usa) y las fija en un fichero `flake.lock`, con el commit exacto de cada una. Con eso, la misma configuración produce el mismo sistema hoy y dentro de un año.

**home-manager** gestiona de forma declarativa tus programas y sus ficheros de configuración (`~/.config/...`). Es la pieza que más adelante permitirá que un solo cambio de paleta se aplique a la terminal, la barra y el lanzador a la vez.


## Cómo comprobar sin romper nada

Antes de contar los pasos, el método que seguí durante todo el proceso, porque es lo más reutilizable de esta serie:

1. Hacer **un único cambio pequeño**.
2. **Compilar sin activar**: `nixos-rebuild build` construye el sistema nuevo y deja un enlace `result`, pero no lo aplica. 
3. **Comparar** el sistema compilado con el que está en marcha:

   ```bash
   nix store diff-closures /run/current-system ./result
   ```
4. Si la comparación muestra exactamente lo esperado, **aplicar** y hacer **commit**.

El paso 3 es la clave. `diff-closures` lista qué paquetes cambian de versión, cuáles entran y cuáles salen. Si estás reorganizando código sin intención de cambiar el sistema, la salida debe estar **vacía**. Si no lo está, algo has tocado sin querer, y te enteras antes de que afecte a tu máquina.

## Paso 1: envolver la configuración en un flake sin cambiar nada

El primer objetivo fue deliberadamente aburrido: que el sistema construido desde el flake fuera **idéntico** al que ya tenía. Nada de reorganizar ni de añadir cosas. Solo cambiar *cómo* se construye.

Primero activé las funciones experimentales que necesitan los flakes, en `configuration.nix`:

```nix
nix.settings.experimental-features = [ "nix-command" "flakes" ];
```

Después moví la configuración a un repositorio git en mi carpeta personal. Así puedo editarla sin `sudo` y la tengo versionada:

```bash
cp -r /etc/nixos ~/nixos-config
cd ~/nixos-config
git init
```

Y creé un `flake.nix` mínimo que se limitaba a envolver mi `configuration.nix` de siempre:

```nix
{
  description = "Mi configuración NixOS";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-26.05";
  };

  outputs = { self, nixpkgs, ... }: {
    nixosConfigurations.nixos = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [ ./configuration.nix ];
    };
  };
}
```

### La rama importa

Un detalle importante: la rama de nixpkgs del flake tiene que ser **la misma** que la del canal que ya usabas. Si estás en la estable 26.05 y escribes `nixos-unstable` porque lo has visto en algún tutorial, este paso, que debía ser neutro, te mete de golpe un salto de kernel y de cientos de paquetes. Para saber qué rama usas:

```bash
sudo nix-channel --list
```

Y otra confusión habitual: `system.stateVersion` **no** indica tu versión de NixOS. Marca con qué versión se instaló el sistema, para que algunos servicios mantengan formatos de datos compatibles, y no se toca nunca, ni siquiera al actualizar.

## Las trampas en las que caí

### El flake solo ve lo que git conoce

La primera compilación dio errores de ficheros "inexistentes" que estaban ahí mismo. Un flake **solo ve los ficheros que git rastrea**. Cada fichero nuevo necesita un `git add` antes de compilar. No hace falta hacer commit, pero sí registrarlo. Esto me volvió a morder varias veces a lo largo del proceso.

### `sudo` dentro del repo deja ficheros de root

Al compilar con `sudo nixos-rebuild`, Nix se ejecuta como root y, al crear el `flake.lock`, lo registra en git **como root**. Resultado: parte de `.git` pasó a ser de root y mi usuario ya no podía hacer commits ("permisos insuficientes para agregar un objeto"). La solución fue devolverme la propiedad:

```bash
sudo chown -R $USER:users ~/nixos-config
```

Y para que no se repitiera, compilar como usuario normal y dejar que `nixos-rebuild` pida privilegios solo para activar:

```bash
nixos-rebuild switch --flake ~/nixos-config#nixos --sudo
```

Fíjate en que no lleva `sudo` delante: es la propia herramienta la que lo usa en el último momento.

### Comprobar que el cambio se ha aplicado de verdad
El subcomando list-generations en NixOS se utiliza para listar los históricos de configuraciones o "generaciones" de tu sistema o de un perfil de usuario. Cada vez que modificas la configuración, actualizas el software o instalas paquetes, Nix/NixOS crea un nuevo estado inmutable (una generación) para que puedas volver a él en cualquier momento si algo falla.

En mi primer intento, `nixos-rebuild list-generations` .me mostró que **no se había creado ninguna generación nueva**: el switch no se había aplicado, y yo creía que sí. Desde entonces, después de cada switch miro esa lista. La generación marcada como actual debe ser la nueva.

## El resultado

Cuando todo cuadró, el `diff-closures` contra el sistema en marcha mostró solo unas pocas actualizaciones menores. El flake había tomado el commit más reciente de la rama 26.05, un poco más nuevo que el de mi canal. Las revisé, apliqué, reinicié por el cambio de kernel y comprobé con `uname -r` que todo arrancaba bien.

Aparentemente no había cambiado nada: el mismo escritorio y los mismos programas. Pero ahora el sistema se construye desde un repositorio git con las versiones fijadas, y cualquier cambio a partir de aquí es pequeño, comprobable y reversible.

En el siguiente artículo: cómo partí ese `configuration.nix` de 300 líneas en módulos, y el borrado de más que habría dejado mi portátil sin arrancar si no hubiera comprobado antes de aplicar.


Enlaces de referencia:
https://wiki.nixos.org/wiki/Flakes
https://nix.dev/manual/nix/2.18/command-ref/new-cli/nix3-store-diff-closures
https://wiki.nixos.org/wiki/Nixos-rebuild
https://nix.dev/manual/nix/2.18/command-ref/nix-env/list-generations

