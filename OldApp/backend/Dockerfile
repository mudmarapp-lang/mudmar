# 1. تحديد بيئة التشغيل
FROM node:18-alpine

# 2. تحديد مجلد العمل ليكون فولدر السيرفر
WORKDIR /usr/src/app/server

# 3. نسخ ملفات package أولاً لتسريع البناء (Docker Caching)
COPY package*.json ./

# 4. تسطيب المكتبات
RUN npm install

# 5. نسخ باقي ملفات المشروع (والتي تتضمن الآن فولدر shared المنسوخ محلياً)
COPY . .

# 6. الخدعة: نقل فولدر shared خطوة للخلف لضبط المسارات
# shared is now inside backend, so we don't need to move it out

# 7. بناء المشروع
RUN npm run build

# 8. فتح البورت وتشغيل السيرفر
EXPOSE 4000
CMD ["npm", "start"]