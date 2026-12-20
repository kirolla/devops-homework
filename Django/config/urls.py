from django.contrib import admin
from django.http import HttpResponse
from django.urls import path
from django_prometheus import exports


def health(request):
    return HttpResponse("OK")


urlpatterns = [
    path('', health, name='health'),
    path('healthz/', health, name='healthz'),
    path('metrics/', exports.ExportToDjangoView, name='prometheus-metrics'),
    path('admin/', admin.site.urls),
]
