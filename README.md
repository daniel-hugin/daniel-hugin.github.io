# Blog (Hugo + PaperMod + GitHub Pages)

## Puesta en marcha (una sola vez)

1. Crea en GitHub un repo público llamado `TU_USUARIO.github.io`.
2. Sustituye `TU_USUARIO`, `TU_PERFIL` y `TU_USUARIO_X` en `hugo.yaml`.
3. En la carpeta del proyecto:

   ```bash
   nix develop                      # o: nix-shell -p hugo git go
   git init -b main
   git submodule add --depth=1 https://github.com/adityatelange/hugo-PaperMod.git themes/PaperMod
   hugo server -D                   # http://localhost:1313
   ```

4. Sube el repo:

   ```bash
   git add . && git commit -m "Blog inicial"
   git remote add origin git@github.com:TU_USUARIO/TU_USUARIO.github.io.git
   git push -u origin main
   ```

5. En GitHub: **Settings → Pages → Build and deployment → Source: GitHub Actions**.
   El siguiente push publica el sitio.

## Día a día

```bash
hugo new posts/mi-articulo/index.md   # crea el artículo con la plantilla
hugo server -D                         # previsualiza (incluye borradores)
# pon draft: false, commit y push → publicado
```

Cada artículo es una carpeta: guarda imágenes junto a `index.md` y referencia
la portada con `cover.image: "portada.png"`.

## Tarjetas en LinkedIn y X

- Rellena siempre `description` y `cover.image` (1200x630).
- Sustituye `static/images/og-default.png` por tu propia imagen por defecto.
- Comprueba cómo se ve el enlace con el
  [Post Inspector de LinkedIn](https://www.linkedin.com/post-inspector/).
  También fuerza a LinkedIn a refrescar la caché si cambias la imagen.

## Dominio propio (opcional)

Crea `static/CNAME` con tu dominio (p. ej. `blog.tudominio.es`), configura el DNS
según la documentación de GitHub Pages, cambia `baseURL` y activa *Enforce HTTPS*.
