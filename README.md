# 🧹 macOS Dev Disk Audit

A **developer-oriented disk audit script** for macOS that helps you quickly identify where your disk space is being consumed.

Designed for developers using tools like:

- Docker
- Xcode
- Node.js / npm / pnpm / yarn
- Flutter / Dart
- Android Studio / Gradle
- Homebrew

The script scans common development caches and artifacts and shows their disk usage.

⚠️ **Important:**  
The script **does not delete anything**. It only reports disk usage.

---

# 🧹 macOS Dev Disk Audit (RU)

Это **bash-скрипт для анализа диска на macOS**, который помогает быстро найти папки, где чаще всего накапливается мусор на машинах разработчиков.

Скрипт проверяет:

- Docker images и volumes
- кеши **Xcode**
- **iOS Simulators**
- кеш **Homebrew**
- кеши **Node.js**
- кеш **Flutter**
- **Gradle / Android Studio**
- системные кеши macOS
- большие файлы
- большие папки
- `node_modules` в проектах (опционально)

Скрипт **ничего не удаляет** — только показывает размер папок.

---

# ✨ Features

✔ Safe — read-only mode  
✔ Fast disk audit  
✔ Finds **large folders and files**  
✔ Shows **common developer caches**  
✔ Optional scan of **node_modules / git / build folders**  
✔ Works on **macOS with Bash**

---

# 🚀 Installation

Clone the repository:

```bash
git clone https://github.com/lilicbush/macos-disk-audit.git
cd macos-disk-audit