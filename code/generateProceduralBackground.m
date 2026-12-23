function bg = generateProceduralBackground(imgH, imgW)

% 종이 배경의 밝기와 그림자에 변화를 준다.

mode = randi(5);

switch mode

    case 1

        level = 235 + 15*rand;

        bg = ones(imgH, imgW, 3) * level;

        noise = randn(imgH, imgW) * 2;

        for c = 1:3
            bg(:,:,c) = bg(:,:,c) + noise;
        end

    case 2

        baseColor = [
            220 + 25*rand, 220 + 25*rand, 215 + 30*rand
        ];

        bg = zeros(imgH, imgW, 3);

        for c = 1:3
            bg(:,:,c) = baseColor(c);
        end

        noise = imgaussfilt( randn(imgH,imgW)*4, 1.5);

        for c = 1:3
            bg(:,:,c) = bg(:,:,c) + noise;
        end

    % 완만한 밝기 변화
    case 3

        [X,Y] = meshgrid( linspace(-1,1,imgW), linspace(-1,1,imgH));

        base = 225 + 20*rand;

        angle = 2*pi*rand;

        gradient = cos(angle)*X + sin(angle)*Y;

        gradientStrength = 8 + 12*rand;

        illumination = base + gradientStrength*gradient;

        bg = zeros(imgH,imgW,3);

        for c = 1:3
            bg(:,:,c) = illumination;
        end

        noise = imgaussfilt( randn(imgH,imgW)*3, 1.5);

        for c = 1:3
            bg(:,:,c) = bg(:,:,c) + noise;
        end

    % 흰 종이 위의 그림자
    case 4

        base = 235 + 15*rand;

        bg = ones(imgH,imgW,3) * base;

        [X,Y] = meshgrid( 1:imgW, 1:imgH);

        cx = -0.2*imgW + 1.4*imgW*rand;

        cy = -0.2*imgH + 1.4*imgH*rand;

        sigmaX = 100 + 200*rand;

        sigmaY = 100 + 200*rand;

        shadow = exp( -((X-cx).^2/(2*sigmaX^2) + (Y-cy).^2/(2*sigmaY^2)));

        shadowStrength = 15 + 30*rand;

        shadowImage = shadowStrength * shadow;

        for c = 1:3
            bg(:,:,c) = bg(:,:,c) - shadowImage;
        end

        noise = imgaussfilt( randn(imgH,imgW)*3, 1.5);

        for c = 1:3
            bg(:,:,c) = bg(:,:,c) + noise;
        end

    % 종이 색온도 변화
    case 5

        base = 225 + 20*rand;

        tintType = randi(3);

        switch tintType

            case 1
                tint = [1.00 1.00 1.00];

            case 2
                tint = [1.00 0.97 0.93];

            case 3
                tint = [0.95 0.98 1.00];

        end

        bg = zeros(imgH,imgW,3);

        for c = 1:3
            bg(:,:,c) = base * tint(c);
        end

        noise = imgaussfilt( randn(imgH,imgW)*4, 1.0);

        for c = 1:3
            bg(:,:,c) = bg(:,:,c) + noise;
        end

end

bg = uint8( min( max(bg,0), 255));

end
