# dashboard_app/views.py
from django.shortcuts import render, redirect
from django.contrib.auth import login, authenticate, logout
from django.contrib.auth.decorators import login_required
from django.contrib import messages
from .forms import CustomUserCreationForm, UserProfileForm
from .models import DashboardData
from django.db.models import Count, Sum, Avg
import random
from datetime import datetime, timedelta

def home(request):
    if request.user.is_authenticated:
        return redirect('dashboard')
    return redirect('login')

def login_view(request):
    if request.user.is_authenticated:
        return redirect('dashboard')
    
    if request.method == 'POST':
        username = request.POST.get('username')
        password = request.POST.get('password')
        user = authenticate(request, username=username, password=password)
        
        if user is not None:
            login(request, user)
            return redirect('dashboard')
        else:
            messages.error(request, 'Invalid username or password.')
    
    return render(request, 'dashboard_app/login.html')

def register_view(request):
    if request.user.is_authenticated:
        return redirect('dashboard')
    
    if request.method == 'POST':
        form = CustomUserCreationForm(request.POST)
        if form.is_valid():
            user = form.save()
            login(request, user)
            messages.success(request, 'Registration successful!')
            return redirect('dashboard')
        else:
            messages.error(request, 'Registration failed. Please check the form.')
    else:
        form = CustomUserCreationForm()
    
    return render(request, 'dashboard_app/register.html', {'form': form})

def logout_view(request):
    logout(request)
    return redirect('login')

@login_required
def dashboard(request):
    # Generate sample data for dashboard
    if DashboardData.objects.count() == 0:
        categories = ['Sales', 'Users', 'Revenue', 'Products']
        for i in range(1, 13):
            for category in categories:
                DashboardData.objects.create(
                    title=f"{category} {i}",
                    value=random.randint(10, 1000),
                    category=category
                )
    
    # Get dashboard stats
    total_sales = DashboardData.objects.filter(category='Sales').aggregate(Sum('value'))['value__sum'] or 0
    total_users = DashboardData.objects.filter(category='Users').aggregate(Sum('value'))['value__sum'] or 0
    total_revenue = DashboardData.objects.filter(category='Revenue').aggregate(Sum('value'))['value__sum'] or 0
    total_products = DashboardData.objects.filter(category='Products').aggregate(Sum('value'))['value__sum'] or 0
    
    # Get recent activities
    recent_activities = DashboardData.objects.all().order_by('-created_at')[:10]
    
    # Get category distribution
    category_data = DashboardData.objects.values('category').annotate(total=Sum('value')).order_by('-total')
    
    context = {
        'total_sales': total_sales,
        'total_users': total_users,
        'total_revenue': total_revenue,
        'total_products': total_products,
        'recent_activities': recent_activities,
        'category_data': category_data,
        'user': request.user,
    }
    
    return render(request, 'dashboard_app/dashboard.html', context)

@login_required
def profile(request):
    if request.method == 'POST':
        form = UserProfileForm(request.POST, instance=request.user.userprofile)
        if form.is_valid():
            form.save()
            messages.success(request, 'Profile updated successfully!')
            return redirect('profile')
    else:
        form = UserProfileForm(instance=request.user.userprofile)
    
    return render(request, 'dashboard_app/profile.html', {'form': form})