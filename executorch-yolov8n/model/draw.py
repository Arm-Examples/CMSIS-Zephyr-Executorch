import cv2

# Load the image
img = cv2.imread('bus.jpg')
# img = cv2.imread('dog.jpg')

# u85 Bus Detection results: [x1, y1, x2, y2, class, score, label]
detections = [
    [1.7, 48.5, 219.9, 152.3, 5, 0.866, 'bus'],
    [62.3, 84.0, 93.5, 177.4, 0, 0.866, 'person'],
    [187.0, 71.0, 223.0, 180.0, 0, 0.866, 'person'],
    [11.3, 81.4, 64.9, 190.4, 0, 0.866, 'person'],
]

# u-55 bus
# detections = [
#     [79.6, 79.6, 79.6, 79.6, 0, 0.866, 'bus'],
#     [71.8, 153.2, 73.6, 153.2, 0, 0.866, 'person'],
#     [86.6, 153.2, 86.6, 153.2, 0, 0.866, 'person'],
#     [201.7, 153.2, 201.7, 153.2, 0, 0.866, 'person'],
#     [214.7, 153.2, 216.4, 153.2, 0, 0.866, 'person'],
#     [8.7, 167.1, 22.5, 167.1, 0, 0.866, 'person'],
#     [39.8, 167.1, 39.8, 167.1, 0, 0.866, 'person'],
#     [201.7, 167.1, 201.7, 167.1, 0, 0.866, 'person'],
#     [214.7, 167.1, 216.4, 167.1, 0, 0.866, 'person'],
#     [55.4, 153.2, 55.4, 153.2, 0, 0.866, 'person'],
# ]


for det in detections:
    x1, y1, x2, y2, cls, score, label = det
    pt1 = (int(x1), int(y1))
    pt2 = (int(x2), int(y2))
    color = (0, 255, 0) if label == 'bus' else (255, 0, 0)
    cv2.rectangle(img, pt1, pt2, color, 1)
    text = f"{label} {score:.2f}"
    cv2.putText(img, text, (int(x1), int(y1)-10), cv2.FONT_HERSHEY_SIMPLEX, 0.5, color, 2)

cv2.imshow('Detections', img)
cv2.waitKey(0)
cv2.destroyAllWindows()
