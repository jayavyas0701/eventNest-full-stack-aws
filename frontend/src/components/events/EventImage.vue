<script setup>
import { computed, ref, watch } from 'vue'

const props = defineProps({
  event: { type: Object, required: true },
  rounded: { type: String, default: '' },
  showLabel: { type: Boolean, default: true },
})

/** When organizers leave image empty, use a curated stock photo per category (Unsplash). */
const CATEGORY_PHOTO = {
  technology:
    'https://images.unsplash.com/photo-1540575467063-178a50c2df87?auto=format&fit=crop&w=1200&q=85',
  music:
    'https://images.unsplash.com/photo-1459749411175-04bf5292ceea?auto=format&fit=crop&w=1200&q=85',
  business:
    'https://images.unsplash.com/photo-1517245386807-bb43f82c33c4?auto=format&fit=crop&w=1200&q=85',
  'sports-fitness':
    'https://images.unsplash.com/photo-1461896836934-ffe607ba8211?auto=format&fit=crop&w=1200&q=85',
  'food-drink':
    'https://images.unsplash.com/photo-1555939594-58d7cb561ad1?auto=format&fit=crop&w=1200&q=85',
  'arts-culture':
    'https://images.unsplash.com/photo-1533929736458-ca588d460046?auto=format&fit=crop&w=1200&q=85',
  education:
    'https://images.unsplash.com/photo-1523240795612-9a054b0db644?auto=format&fit=crop&w=1200&q=85',
  community:
    'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&w=1200&q=85',
  default:
    'https://images.unsplash.com/photo-1492684223066-81342ee5ff30?auto=format&fit=crop&w=1200&q=85',
}

// Tailwind gradient fallback if photo URL fails to load.
const CATEGORY_STYLE = {
  technology:      { from: 'from-indigo-500',  to: 'to-violet-700',  glyph: '⌘' },
  music:           { from: 'from-pink-500',    to: 'to-rose-700',    glyph: '♪' },
  business:        { from: 'from-slate-700',   to: 'to-blue-900',    glyph: '◆' },
  'sports-fitness':{ from: 'from-emerald-500', to: 'to-teal-700',    glyph: '⚡' },
  'food-drink':    { from: 'from-amber-500',   to: 'to-orange-700',  glyph: '◍' },
  'arts-culture':  { from: 'from-fuchsia-500', to: 'to-purple-700',  glyph: '✦' },
  education:       { from: 'from-sky-500',     to: 'to-cyan-700',    glyph: '◎' },
  community:       { from: 'from-teal-500',    to: 'to-cyan-700',    glyph: '❋' },
  default:         { from: 'from-primary-600', to: 'to-primary-800', glyph: '✦' },
}

const imageFailed = ref(false)
watch(
  () => [props.event?.id, props.event?.image_url, props.event?.category?.slug],
  () => {
    imageFailed.value = false
  },
)

const photoSrc = computed(() => {
  if (imageFailed.value) return null
  if (props.event?.image_url) return props.event.image_url
  const slug = props.event?.category?.slug
  return CATEGORY_PHOTO[slug] || CATEGORY_PHOTO.default
})

const style = computed(() => {
  const slug = props.event?.category?.slug
  return CATEGORY_STYLE[slug] || CATEGORY_STYLE.default
})

const initials = computed(() => {
  const t = (props.event?.title || '').trim()
  if (!t) return '✦'
  const words = t.split(/\s+/).slice(0, 2)
  return words.map((w) => w[0]).join('').toUpperCase()
})
</script>

<template>
  <div :class="['relative overflow-hidden bg-gray-100', rounded]">
    <img
      v-if="photoSrc"
      :src="photoSrc"
      :alt="event.title"
      loading="lazy"
      class="w-full h-full object-cover transition-transform duration-500 group-hover:scale-[1.03]"
      @error="imageFailed = true"
    />

    <!-- Gradient fallback: explicit image only, or stock photo failed -->
    <div
      v-else
      :class="['w-full h-full bg-gradient-to-br', style.from, style.to, 'relative']"
    >
      <!-- Subtle dot pattern overlay -->
      <div
        class="absolute inset-0 opacity-25"
        style="background-image: radial-gradient(circle at 1px 1px, rgba(255,255,255,0.6) 1px, transparent 0); background-size: 22px 22px;"
      />
      <!-- Soft radial highlight -->
      <div
        class="absolute -top-1/3 -right-1/3 w-2/3 h-2/3 rounded-full"
        style="background: radial-gradient(circle, rgba(255,255,255,0.25) 0%, transparent 70%);"
      />

      <div class="relative h-full flex flex-col items-center justify-center text-white p-6 text-center">
        <span class="font-display font-bold text-5xl md:text-6xl tracking-tight drop-shadow-sm">
          {{ initials }}
        </span>
        <span
          v-if="showLabel && event.category"
          class="mt-3 text-[10px] md:text-xs uppercase tracking-[0.2em] font-semibold opacity-90"
        >
          {{ event.category.name }}
        </span>
        <span v-else class="mt-3 text-2xl opacity-90">{{ style.glyph }}</span>
      </div>
    </div>
  </div>
</template>
