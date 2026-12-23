% AprilTag 평면에서 자석 중심(mm)과 방향각(S극 → N극)을 구한다.
clear; clc; close all;
maxFrames = inf;
useTracking = true;
showVideo = true;
startTime = 0;
if maxFrames <= 0, error("maxFrames must be positive"); end
modelPath = fullfile(pwd,"trainedMagnetYOLO.mat");
if ~isfile(modelPath), modelPath = "trainedMagnetYOLO.mat"; end

%% YOLO 검출기

modelData = load( modelPath, "trainedDetector");

trainedDetector = modelData.trainedDetector;

%% 입력 영상

video = VideoReader( "magnet_tracking_input.MOV");

%% AprilTag 배치와 평면 좌표계

% 영상 기준 왼쪽 위부터 시계 방향으로 ID 0, 3, 2, 1

tagIDs = [0 3 2 1];

% 태그 중심 간 거리 (mm)
widthMM  = 125;
heightMM = 90;

worldPoints = [
    -widthMM/2   -heightMM/2
     widthMM/2   -heightMM/2
     widthMM/2    heightMM/2
    -widthMM/2    heightMM/2
];

tform = [];

savedTagBoxes = zeros(4,4);
savedTagCenters = NaN(4,2);

%% 검출 조건

threshold = 0.05;

minRedPixels = 15;
minRedRatio = 0.015;

maxTagOverlap = 1.0;
minPolePixels = 10;

arrowScale = 0.7;

frameCount = 0;
video.CurrentTime = startTime;
trackInterval = 5;
previousBox = [];
previousCenter = [NaN NaN];
referenceArea = NaN;
lastYoloSuccess = -Inf;
yoloCalls = 0;
modeHistory = strings(0,1);

%% 프레임별 추적 결과

timeHistory = [];
xHistory = [];
yHistory = [];
angleHistory = [];
scoreHistory = [];

runTimer = tic;
yoloTimeTotal = 0;

%% 영상 표시

fig = figure( "Name", "Magnet XY Orientation Tracking", "NumberTitle", "off", "Visible", "off");

if showVideo, set(fig,"Visible","on"); end
ax = axes("Parent", fig);

I0 = zeros( video.Height, video.Width, 3, "uint8");

hImage = imshow(I0, "Parent", ax);

hold(ax, "on");

hContour = plot( ax, NaN, NaN, "g-", "LineWidth", 2);

hCenter = plot( ax, NaN, NaN, "y+", "MarkerSize", 12, "LineWidth", 2);
set(hCenter, "Visible", "off");
hTags = plot( ax, NaN, NaN, "bo", "MarkerSize", 7, "LineWidth", 2);

% 화살표는 자석 중심에서 N극 방향으로 그린다.
hArrow = quiver( ax, NaN, NaN, NaN, NaN, 0, "Color", "yellow", "LineWidth", 2.5, "MaxHeadSize", 1.5);

titleHandle = title( ax, "Magnet XY + Orientation", "FontSize", 12);

%% 자석 추적

figXY = figure("Name", "Magnet XY Trajectory");
axXY = axes("Parent", figXY);

hold(axXY, "on");
grid(axXY, "on");
axis(axXY, "equal");

xlim(axXY, [-150 150]);
ylim(axXY, [-150 150]);

xticks(axXY, -150:50:150);
yticks(axXY, -150:50:150);

axis(axXY, "square");
axis(axXY, "manual");

xline(axXY, 0, "k--");
yline(axXY, 0, "k--");

xlabel(axXY, "X (mm)");
ylabel(axXY, "Y (mm)");

hPath = plot(axXY, NaN, NaN, "b-", "LineWidth", 1.5);

hMagnet = plot(axXY, NaN, NaN, "ro", "MarkerFaceColor", "r", "MarkerSize", 8);

title(axXY, "Magnet XY Trajectory");

while hasFrame(video) && isgraphics(fig) && frameCount < maxFrames

    I = readFrame(video);

    frameCount = frameCount + 1;

    timeSec = startTime + (frameCount-1) / video.FrameRate;

    imgH = size(I,1);
    imgW = size(I,2);

    % 카메라와 태그가 고정돼 있어 처음 구한 변환을 재사용한다.

    if isempty(tform)

        [ids, locations] = readAprilTag( I, "tag36h11");

        imagePoints = zeros(4,2);
        tempTagBoxes = zeros(4,4);
        found = false(4,1);

        for k = 1:4

            idx = find( ids == tagIDs(k), 1);

            if isempty(idx)
                continue;
            end

            corners = locations(:,:,idx);

            imagePoints(k,:) = mean(corners,1);

            tempTagBoxes(k,:) = [
                min(corners(:,1)), min(corners(:,2)), max(corners(:,1)), max(corners(:,2))
            ];

            found(k) = true;

        end

        if all(found)

            try

                tform = fitgeotform2d( imagePoints, worldPoints, "projective");

                savedTagBoxes = tempTagBoxes;
                savedTagCenters = imagePoints;

                set(hTags, "XData", savedTagCenters(:,1), "YData", savedTagCenters(:,2));

                fprintf( "AprilTag calibration complete.\n");

            catch ME

                warning( "AprilTag calibration failed: %s", ME.message);

            end

        end

    end

    % 추적에 실패하면 같은 프레임에서 YOLO로 다시 검출한다.
    canTrack = useTracking && ~isempty(previousBox);
    if canTrack && frameCount-lastYoloSuccess < trackInterval
        attemptModes = ["Track","YOLO"];
    elseif canTrack
        attemptModes = ["YOLO","Track"];
    else
        attemptModes = "YOLO";
    end
    acceptedMode = "Missing";
    for attemptMode = attemptModes
        trackingNow = attemptMode == "Track";
        if trackingNow
            bbox = previousBox;
            bestScore = NaN;
        else
            yoloCalls = yoloCalls + 1;

    yoloStart = tic;

    if ~isempty(tform)

    margin = 80;

    roiX1 = max(1, floor(min(savedTagBoxes(:,1)) - margin));
    roiY1 = max(1, floor(min(savedTagBoxes(:,2)) - margin));

    roiX2 = min(imgW, ceil(max(savedTagBoxes(:,3)) + margin));
    roiY2 = min(imgH, ceil(max(savedTagBoxes(:,4)) + margin));

    roiImage = I(roiY1:roiY2, roiX1:roiX2, :);

    [bboxes, scores, ~] = detect( trainedDetector, roiImage, Threshold=threshold, ExecutionEnvironment="cpu");

    % 검출 영역을 원본 영상 좌표로 복원
    bboxes(:,1) = bboxes(:,1) + roiX1 - 1;
    bboxes(:,2) = bboxes(:,2) + roiY1 - 1;

else

    [bboxes, scores, ~] = detect( trainedDetector, I, Threshold=threshold, ExecutionEnvironment="cpu");

end

    yoloTimeTotal = yoloTimeTotal + toc(yoloStart);

    bbox = [];
    bestScore = NaN;

    for j = 1:size(bboxes,1)

        candidate = bboxes(j,:);

        x1 = max(1, floor(candidate(1)));
        y1 = max(1, floor(candidate(2)));

        x2 = min(imgW, ceil(candidate(1)+candidate(3)));

        y2 = min(imgH, ceil(candidate(2)+candidate(4)));

        if x2 <= x1 || y2 <= y1
            continue;
        end

        % 태그와 겹치는 후보 제외

        candidateArea = (x2-x1)*(y2-y1);

        isTag = false;

        if ~isempty(tform)

            for t = 1:4

                tagBox = savedTagBoxes(t,:);

                overlapW = max(0, min(x2,tagBox(3)) - max(x1,tagBox(1)));

                overlapH = max(0, min(y2,tagBox(4)) - max(y1,tagBox(2)));

                overlapArea = overlapW * overlapH;

                overlapRatio = overlapArea / max(candidateArea,1);

                if overlapRatio > maxTagOverlap

                    isTag = true;
                    break;

                end

            end

        end

        if isTag
            continue;
        end

        % N극의 빨간색으로 후보를 한 번 더 확인

        patch = I(y1:y2, x1:x2, :);

        hsvP = rgb2hsv(patch);
        rgbP = im2double(patch);

        Hp = hsvP(:,:,1);
        Sp = hsvP(:,:,2);
        Vp = hsvP(:,:,3);

        Rp = rgbP(:,:,1);
        Gp = rgbP(:,:,2);
        Bp = rgbP(:,:,3);

        candidateRed = ((Hp < 0.07) | (Hp > 0.96)) & Sp > 0.40 & Vp > 0.15 & Rp > 1.4*Gp & Rp > 1.4*Bp;

        redPixels = nnz(candidateRed);

        redRatio = redPixels / numel(candidateRed);

        if redPixels < minRedPixels || redRatio < minRedRatio

            continue;

        end

        if isnan(bestScore) || scores(j) > bestScore

            bestScore = scores(j);
            bbox = candidate;

        end

    end

        end

    centerX = NaN;
    centerY = NaN;

    contourX = [];
    contourY = [];

    northX = NaN;
    northY = NaN;

    southX = NaN;
    southY = NaN;

    Xmm = NaN;
    Ymm = NaN;

    angleDeg = NaN;

    % 자석 전체 윤곽을 구한 뒤 두 극의 중심을 따로 계산한다.

    if ~isempty(bbox)

        bx = bbox(1);
        by = bbox(2);

        bw = bbox(3);
        bh = bbox(4);

cropX1 = max(1, floor(bx - 0.7*bw));
cropY1 = max(1, floor(by - 0.7*bh));

cropX2 = min(imgW, ceil(bx + 1.7*bw));
cropY2 = min(imgH, ceil(by + 1.7*bh));

        if cropX2 > cropX1 && cropY2 > cropY1

            crop = I( cropY1:cropY2, cropX1:cropX2, :);

            hsvCrop = rgb2hsv(crop);
            rgbCrop = im2double(crop);

            H = hsvCrop(:,:,1);
            S = hsvCrop(:,:,2);
            V = hsvCrop(:,:,3);

            R = rgbCrop(:,:,1);
            G = rgbCrop(:,:,2);
            B = rgbCrop(:,:,3);

            redMask = ((H < 0.07) | (H > 0.8)) & S > 0.2 & V > 0.02 & R > 0.8*G & R > 0.8*B;

            blackMask = V < 0.30 & R < 0.33 & G < 0.33 & B < 0.33;

magnetMask = redMask | blackMask;

            % 두 색 영역 사이의 작은 틈을 연결해 한 자석으로 처리한다.
magnetMask = imclose( magnetMask, strel("disk",7));

magnetMask = imfill(magnetMask, "holes");

magnetMask = bwareaopen(magnetMask, 20);

            CC = bwconncomp(magnetMask);

            bestComponent = 0;
            bestArea = 0;

            for c = 1:CC.NumObjects

                pixels = CC.PixelIdxList{c};

                componentRed = nnz(redMask(pixels));

                componentArea = numel(pixels);

                if componentRed < minPolePixels
                    continue;
                end

                if componentArea > bestArea

                    bestArea = componentArea;
                    bestComponent = c;

                end

            end

            if bestComponent > 0

                cleanMask = false(size(magnetMask));

                cleanMask( CC.PixelIdxList{bestComponent}) = true;

                boundaries = bwboundaries(cleanMask);

                if ~isempty(boundaries)

                    bd = boundaries{1};

                    contourX = bd(:,2) + cropX1 - 1;

                    contourY = bd(:,1) + cropY1 - 1;

                end

                stats = regionprops( cleanMask, "Centroid");

                if ~isempty(stats)

                    p = stats(1).Centroid;

                    centerX = p(1) + cropX1 - 1;

                    centerY = p(2) + cropY1 - 1;

                end

                % 빨간색은 N극, 검은색은 S극으로 구분한다.

                redPoleMask = redMask & cleanMask;

                blackPoleMask = blackMask & cleanMask;

                if nnz(redPoleMask) >= minPolePixels && nnz(blackPoleMask) >= minPolePixels

                    northStats = regionprops( redPoleMask, "Area", "Centroid");

                    southStats = regionprops( blackPoleMask, "Area", "Centroid");

                    if ~isempty(northStats) && ~isempty(southStats)

                        [~, ni] = max([northStats.Area]);

                        [~, si] = max([southStats.Area]);

                        nLocal = northStats(ni).Centroid;

                        sLocal = southStats(si).Centroid;

                        northX = nLocal(1) + cropX1 - 1;

                        northY = nLocal(2) + cropY1 - 1;

                        southX = sLocal(1) + cropX1 - 1;

                        southY = sLocal(2) + cropY1 - 1;

                    end

                end

            end

        end

    end

        % 중심과 면적의 급변, 탐색 영역 경계에서 잘린 자석을 확인한다.
        validCenter = isfinite(centerX) && isfinite(centerY) && ~isempty(contourX);
        validPoles = all(isfinite([northX northY southX southY])) && hypot(northX-southX,northY-southY)>1;
        strictRedCount = 0;
        if validCenter
            strictRed = ((H<0.07)|(H>0.96)) & S>0.40 & V>0.15 & R>1.4*G & R>1.4*B;
            strictRedCount = nnz(strictRed & cleanMask);
        end
        if trackingNow
            if validCenter
                areaRatio = bestArea / max(referenceArea,1);
                maxJump = max(12,0.50*max(previousBox(3:4)));
                touchesCrop = any([min(contourX)<=cropX1+1, max(contourX)>=cropX2-1, min(contourY)<=cropY1+1, max(contourY)>=cropY2-1]);
                trackingOK = validPoles && strictRedCount>=minPolePixels && areaRatio>=0.55 && areaRatio<=1.8 && ~touchesCrop && hypot(centerX-previousCenter(1),centerY-previousCenter(2))<=maxJump;
            else
                trackingOK = false;
            end
            if ~trackingOK
                centerX=NaN; centerY=NaN; contourX=[]; contourY=[];
                northX=NaN; northY=NaN; southX=NaN; southY=NaN;
                continue;
            end
        elseif ~validCenter
            continue;
        end
        acceptedMode = attemptMode;
        if ~trackingNow
            lastYoloSuccess = frameCount;
            referenceArea = bestArea;
        end
        if validPoles && strictRedCount>=minPolePixels
            previousBox = [min(contourX),min(contourY), max(2,max(contourX)-min(contourX)+1),max(2,max(contourY)-min(contourY)+1)];
            previousCenter = [centerX centerY];
        else
            previousBox = [];
        end
        break;
    end
    if acceptedMode == "Missing"
        previousBox = [];
        centerX=NaN; centerY=NaN; contourX=[]; contourY=[];
        northX=NaN; northY=NaN; southX=NaN; southY=NaN;
    end
    modeHistory(end+1,1)=acceptedMode;
    % 영상 좌표를 실험 평면 좌표(mm)로 변환

    if ~isempty(tform) && isfinite(centerX) && isfinite(centerY)

        [Xmm, Ymm] = transformPointsForward(tform, centerX, centerY);

    end

    % 방향각은 실험 평면에서 S극 → N극 기준으로 계산한다.

    if ~isempty(tform) && all(isfinite( [northX,northY,southX,southY]))

        [nWX, nWY] = transformPointsForward(tform, northX, northY);

        [sWX, sWY] = transformPointsForward(tform, southX, southY);

        dxWorld = nWX - sWX;
        dyWorld = nWY - sWY;

        if hypot(dxWorld,dyWorld) > 1

            angleDeg = mod( atan2d(dyWorld,dxWorld), 360);

        end

    end

    timeHistory(end+1,1) = timeSec;

    xHistory(end+1,1) = Xmm;
    yHistory(end+1,1) = Ymm;

    if isgraphics(figXY)

    set(hPath, "XData", xHistory, "YData", yHistory);

set(hMagnet, "XData", Xmm, "YData", Ymm);

title(axXY, sprintf( "X = %.2f mm | Y = %.2f mm", Xmm, Ymm));

drawnow limitrate;

    end
    
    angleHistory(end+1,1) = angleDeg;

    if isfinite(centerX) && isfinite(centerY)

        scoreHistory(end+1,1) = bestScore;

    else

        scoreHistory(end+1,1) = NaN;

    end

    if showVideo
    set(hImage, "CData", I);

    if ~isempty(contourX)

        set(hContour, "XData", contourX, "YData", contourY);

    else

        set(hContour, "XData", NaN, "YData", NaN);

    end

    set(hCenter, "XData", centerX, "YData", centerY);

    % 영상에 그릴 화살표는 픽셀 좌표를 사용한다.

    if isfinite(angleDeg) && all(isfinite([centerX,centerY, northX,northY, southX,southY]))

        dxImage = northX - southX;
        dyImage = northY - southY;

        vectorLength = hypot( dxImage, dyImage);

        if vectorLength > 1

            ux = dxImage / vectorLength;
            uy = dyImage / vectorLength;

            arrowLength = arrowScale * max(bbox(3), bbox(4));

            set(hArrow, "XData", centerX, "YData", centerY, "UData", arrowLength*ux, "VData", arrowLength*uy);

        else

            set(hArrow, "XData", NaN, "YData", NaN, "UData", NaN, "VData", NaN);

        end

    else

        set(hArrow, "XData", NaN, "YData", NaN, "UData", NaN, "VData", NaN);

    end

    if isfinite(Xmm) && isfinite(Ymm)

        if isfinite(angleDeg)

            infoLine = sprintf( "X %.1f mm, Y %.1f mm, Angle %.1f deg", Xmm, Ymm, angleDeg);

        else

            infoLine = sprintf( "X %.1f mm, Y %.1f mm, Angle unavailable", Xmm, Ymm);

        end

    elseif isempty(tform)

        infoLine = "Waiting for four AprilTags";

    else

        infoLine = "Magnet not detected";

    end

    set(titleHandle, "String", {
            sprintf("Frame %d", frameCount)
            infoLine
        });

    drawnow limitrate;
    end

    if mod(frameCount,30) == 0

        fprintf( "Processed %d frames | %.2f FPS\n", frameCount, frameCount/max(toc(runTimer),eps));

    end

end

%% 추적 결과 저장

trackingData = table( timeHistory, xHistory, yHistory, angleHistory, 'VariableNames', {'Time_s', 'X_mm', 'Y_mm', 'Angle_deg', });

elapsed=toc(runTimer);
result=struct("frames",frameCount,"fps",frameCount/max(elapsed,eps), "yoloCalls",yoloCalls,"yoloTime",yoloTimeTotal/max(yoloCalls,1), "validXY",nnz(isfinite(xHistory)&isfinite(yHistory)), "validAngle",nnz(isfinite(angleHistory)),"trackingCount",nnz(modeHistory=="Track"), "data",trackingData,"source",modeHistory);
fprintf("Frames: %d | XY: %d | Angle: %d | FPS: %.2f | YOLO calls: %d | Tracked: %d\n", result.frames,result.validXY,result.validAngle,result.fps,result.yoloCalls,result.trackingCount);
if isinf(maxFrames)
    outPath=fullfile(fileparts(mfilename("fullpath")),"magnet_XY_orientation_fast.csv");
    writetable(trackingData,outPath);
    fprintf("CSV: %s\n",outPath);
end
if ~showVideo || ~isinf(maxFrames)
    if isgraphics(fig), close(fig); end
    return;
end
%% XY 궤적

validXY = isfinite(xHistory) & isfinite(yHistory);

figure("Name", "XY Trajectory");

if any(validXY)

    plot( xHistory(validXY), yHistory(validXY), "b.-", "LineWidth", 1.5);

else

    text(0.5, 0.5, "No valid XY coordinates", "HorizontalAlignment", "center");

end

xlabel("X (mm)");
ylabel("Y (mm)");

title("Magnet XY Trajectory");

axis equal;
grid on;

%% 시간에 따른 방향각

validAngle = isfinite(angleHistory);

figure("Name", "Orientation vs Time");

if any(validAngle)

    plot( timeHistory(validAngle), angleHistory(validAngle), "m.");

else

    text(0.5, 0.5, "No valid orientation values", "HorizontalAlignment", "center");

end

xlabel("Time (s)");
ylabel("Orientation (deg)");

title("Magnet Orientation (0-360 deg)");

ylim([0 360]);
grid on;
