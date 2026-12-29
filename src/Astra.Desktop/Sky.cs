using Avalonia;
using Avalonia.Controls;
using Avalonia.Media;

namespace Astra.Desktop;

public sealed class Sky : Control
{
    public override void Render(DrawingContext context)
    {
        var random = new Random(305);
        double w = Bounds.Width, h = Bounds.Height;
        var haze = new RadialGradientBrush
        {
            GradientStops = new GradientStops
            {
                new(Color.Parse("#223579FF"), 0), new(Colors.Transparent, 1)
            }
        };
        for (int i = 0; i < 175; i++)
        {
            var star = new Point(random.NextDouble()*w, random.NextDouble()*h);
            var radius = random.NextDouble()*.8 + .25;
            using var opacity = context.PushOpacity(random.NextDouble()*.55 + .15);
            context.DrawEllipse(Brushes.AliceBlue, null, star, radius, radius);
            if (i % 37 != 0) continue;
            context.DrawEllipse(haze, null, star, 15, 15);
            context.DrawEllipse(Brushes.White, null, star, .6, 4);
            context.DrawEllipse(Brushes.White, null, star, 4, .6);
        }
    }
}
