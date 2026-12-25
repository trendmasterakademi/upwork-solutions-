interface ResponsivePictureProps {
  srcBase: string; // e.g. "/site-media/hero"
  alt: string;
  className?: string;
  width?: number;
  height?: number;
  priority?: boolean;
}

export function ResponsivePicture({
  srcBase,
  alt,
  className = '',
  width = 1200,
  height = 630,
  priority = false,
}: ResponsivePictureProps) {
  // Strip extension if present
  const cleanBase = srcBase.replace(/\.(webp|avif|jpg|jpeg|png)$/i, '');

  return (
    <picture className="block">
      <source
        type="image/avif"
        srcSet={`${cleanBase}-480w.avif 480w, ${cleanBase}-800w.avif 800w, ${cleanBase}-1200w.avif 1200w`}
        sizes="(max-width: 640px) 480px, (max-width: 1024px) 800px, 1200px"
      />
      <source
        type="image/webp"
        srcSet={`${cleanBase}.webp 1200w`}
        sizes="(max-width: 640px) 480px, (max-width: 1024px) 800px, 1200px"
      />
      <img
        src={`${cleanBase}.webp`}
        alt={alt}
        width={width}
        height={height}
        loading={priority ? 'eager' : 'lazy'}
        fetchPriority={priority ? 'high' : 'auto'}
        decoding="async"
        className={className}
      />
    </picture>
  );
}
