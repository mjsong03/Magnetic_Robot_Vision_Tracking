clear;
clc;
close all;

%% 학습 모델 불러오기

load("trainedMagnetYOLO.mat");

video = VideoReader( "data/IMG_9907.MOV");

fig = figure;
ax = axes(fig);

%% 첫 프레임
I = readFrame(video);

hImage = imshow(I, "Parent", ax);
hold(ax, "on");

hContour = plot( ax, NaN, NaN, "LineWidth", 3);

hCenter = plot( ax, NaN, NaN, "o", "MarkerSize", 8, "LineWidth", 2);

hText = text( ax, 1, 1, "", "FontSize", 14, "FontWeight", "bold");

titleHandle = title(ax, "");

%% 검출 조건

threshold = 0.1;

frameCount = 0;

%% 프레임별 자석 검출

while hasFrame(video) && isvalid(fig)

    I = readFrame(video);

    frameCount = frameCount + 1;

    [bboxes, scores, labels] = detect( trainedDetector, I, Threshold=threshold);

    % 여러 후보 중 검출 점수가 가장 높은 하나만 사용

    if ~isempty(scores)

        [~, bestIdx] = max(scores);

        bboxes = bboxes(bestIdx,:);
        scores  = scores(bestIdx);
        labels  = labels(bestIdx);

    end

    contourX = [];
    contourY = [];

    centerX = NaN;
    centerY = NaN;

    if ~isempty(scores)

        bbox = bboxes(1,:);

        boxX = bbox(1);
        boxY = bbox(2);
        boxW = bbox(3);
        boxH = bbox(4);

        % 자석 윤곽이 잘리지 않도록 검출 영역 확장

        padX = 0.25 * boxW;
        padY = 0.40 * boxH;

        cropX1 = floor( boxX - padX);

        cropY1 = floor( boxY - padY);

        cropX2 = ceil( boxX + boxW + padX);

        cropY2 = ceil( boxY + boxH + padY);

        cropX1 = max(1, cropX1);
        cropY1 = max(1, cropY1);

        cropX2 = min( size(I,2), cropX2);

        cropY2 = min( size(I,1), cropY2);

        if cropX2 > cropX1 && cropY2 > cropY1

            crop = I( cropY1:cropY2, cropX1:cropX2, :);

            hsvCrop = rgb2hsv(crop);

            H = hsvCrop(:,:,1);
            S = hsvCrop(:,:,2);
            V = hsvCrop(:,:,3);

            Rch = double(crop(:,:,1)) / 255;

            Gch = double(crop(:,:,2)) / 255;

            Bch = double(crop(:,:,3)) / 255;

            redMask = ((H < 0.10) | (H > 0.95)) & S > 0.30 & V > 0.10 & Rch > 1.3 * Gch & Rch > 1.3 * Bch;

            blackMask = V < 0.40 & Bch < 1.7 * Rch & Bch < 1.7 * Gch;

            magnetMask = redMask | blackMask;

            magnetMask = bwareaopen( magnetMask, 20);

            magnetMask = imclose( magnetMask, strel("disk",2));

            magnetMask = imfill( magnetMask, "holes");

            CC = bwconncomp( magnetMask);

            if CC.NumObjects > 0

                numPixels = cellfun( @numel, CC.PixelIdxList);

                [~, idx] = max(numPixels);

                cleanMask = false(size(magnetMask));

                cleanMask( CC.PixelIdxList{idx}) = true;

                boundaries = bwboundaries( cleanMask);

                if ~isempty(boundaries)

                    boundary = boundaries{1};

                    % 잘라낸 영역의 좌표를 원본 영상 좌표로 복원

                    contourX = boundary(:,2) + cropX1 - 1;

                    contourY = boundary(:,1) + cropY1 - 1;

                end

                stats = regionprops( cleanMask, "Centroid");

                if ~isempty(stats)

                    centerLocal = stats(1).Centroid;

                    centerX = centerLocal(1) + cropX1 - 1;

                    centerY = centerLocal(2) + cropY1 - 1;

                end

            end

        end

    end

    set( hImage, "CData", I);

    if ~isempty(contourX)

        set( hContour, "XData", contourX, "YData", contourY);

    else

        set( hContour, "XData", NaN, "YData", NaN);

    end

    if ~isnan(centerX) && ~isnan(centerY)

        set( hCenter, "XData", centerX, "YData", centerY);

    else

        set( hCenter, "XData", NaN, "YData", NaN);

    end

    if ~isempty(scores)

        set( hText, "Position", [ bboxes(1,1), max(1,bboxes(1,2)-10), 0 ], "String", sprintf( "magnet %.3f", scores(1)));

    else

        set( hText, "String", "");

    end

    set( titleHandle, "String", sprintf( "Magnet Contour Detection | Frame %d", frameCount));

    drawnow limitrate;

end
