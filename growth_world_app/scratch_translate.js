const fs = require('fs');
const path = require('path');

const arPath = path.join(process.cwd(), 'assets', 'translations', 'ar.json');
const arJson = JSON.parse(fs.readFileSync(arPath, 'utf8'));

const translations = {
  dashboard: 'لوحة التحكم',
  listings: 'الإعلانات',
  add: 'إضافة',
  cancelForm: 'إلغاء النموذج',
  cancelFormDesc: 'هل أنت متأكد أنك تريد الإلغاء؟ ستفقد جميع البيانات.',
  addListing: 'إضافة إعلان',
  basicInfo: 'المعلومات الأساسية',
  nameAr: 'الاسم (عربي)',
  nameEn: 'الاسم (إنجليزي)',
  shortDescAr: 'وصف قصير (عربي)',
  shortDescEn: 'وصف قصير (إنجليزي)',
  descAr: 'الوصف الكامل (عربي)',
  descEn: 'الوصف الكامل (إنجليزي)',
  locationInfo: 'معلومات الموقع',
  cityAr: 'المدينة (عربي)',
  cityEn: 'المدينة (إنجليزي)',
  districtAr: 'الحي/المنطقة (عربي)',
  districtEn: 'الحي/المنطقة (إنجليزي)',
  addressAr: 'العنوان التفصيلي (عربي)',
  addressEn: 'العنوان التفصيلي (إنجليزي)',
  googleMapsUrl: 'رابط خرائط جوجل',
  is24Hours: 'متاح 24 ساعة',
  contactInfo: 'معلومات التواصل',
  phone: 'رقم الهاتف',
  whatsapp: 'رقم الواتساب',
  amenities: 'المرافق والمميزات',
  saveDraft: 'حفظ كمسودة',
  listingPublished: 'تم نشر الإعلان بنجاح!',
  uploadImages: 'رفع الصور',
  listingImages: 'صور الإعلان',
  imagesDesc: 'أضف صوراً عالية الجودة لمساحتك لجذب المزيد من العملاء.',
  tapToUpload: 'اضغط لرفع صورة',
  coverPhoto: 'صورة الغلاف',
  saveForLater: 'حفظ لوقت لاحق',
  publish: 'نشر',
  quickStats: 'إحصائيات سريعة',
  myListings: 'إعلاناتي',
  viewAll: 'عرض الكل',
  pendingReviews: 'مراجعات معلقة',
  activeListings: 'إعلانات نشطة',
  totalViews: 'إجمالي المشاهدات',
  avgRating: 'متوسط التقييم',
  noListings: 'لا يوجد لديك أي إعلانات حتى الآن.',
  noPendingReviews: 'لا توجد مراجعات معلقة للرد عليها.',
  reviewsWaiting: 'مراجعات بانتظار الرد',
  viewReviews: 'عرض المراجعات',
  statusAll: 'الكل',
  statusActive: 'نشط',
  statusPending: 'قيد المراجعة',
  statusDraft: 'مسودة',
  statusRejected: 'مرفوض',
  noListingsFound: 'لم يتم العثور على أي إعلانات.',
  deleteListing: 'حذف الإعلان',
  deleteListingConfirm: 'هل أنت متأكد أنك تريد حذف',
  switchToMember: 'التبديل لحساب مستخدم',
  switchToOwner: 'التبديل لحساب مالك',
  switchToMemberDesc: 'تصفح المساحات وقم بالحجز',
  switchToOwnerDesc: 'إدارة مساحاتك ومتابعة الإحصائيات'
};

if (!arJson.owner) arJson.owner = {};

Object.keys(translations).forEach(k => {
  arJson.owner[k] = translations[k];
});

fs.writeFileSync(arPath, JSON.stringify(arJson, null, 2), 'utf8');
console.log('Arabic translations updated successfully.');
