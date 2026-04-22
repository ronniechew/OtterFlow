<template>
  <div class="min-h-screen bg-gray-50">
    <main class="max-w-7xl mx-auto px-4 sm:px-6 lg:px-8 py-12">
      <div class="text-center">
        <h1 class="text-4xl font-bold text-gray-900 mb-4">
          OtterFlow
        </h1>
        <p class="text-xl text-gray-600 mb-8">
          WhatsApp Webinar Closing System
        </p>
        <p class="text-lg text-gray-500 max-w-3xl mx-auto mb-12">
          Convert leads into sales via WhatsApp with our semi-automated workflow. 
          Perfect for coaches, consultants, and webinar marketers.
        </p>
        
        <div class="flex flex-col sm:flex-row gap-4 justify-center">
          <NuxtLink 
            to="/login" 
            class="inline-flex items-center px-6 py-3 border border-transparent text-base font-medium rounded-md shadow-sm text-white bg-indigo-600 hover:bg-indigo-700 focus:outline-none focus:ring-2 focus:ring-offset-2 focus:ring-indigo-500"
          >
            Get Started
          </NuxtLink>
        </div>
      </div>
    </main>
  </div>
</template>

<script setup lang="ts">
definePageMeta({
  layout: false
})
</script>