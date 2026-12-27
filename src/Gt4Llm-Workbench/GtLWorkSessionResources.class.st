"
I am what one work session costs, as the monitor last measured it: the resident memory of its image process and the disk its session folder uses.

The disk counts the session folder with an installation inside it; agent folders are not counted. The disk usage is read by a long `du` the monitor started at its previous measurement, so it lags one measurement behind. The workbench's Resources view ({{gtMethod:GtLWorkbench>>#gtResourcesFor:}}) lists me per work session.
"
Class {
	#name : 'GtLWorkSessionResources',
	#superclass : 'Object',
	#instVars : [
		'rssKilobytes',
		'diskKilobytes',
		'measuredAt'
	],
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'printing' }
GtLWorkSessionResources class >> megabytesText: aKilobytes [
	^ aKilobytes
		ifNil: [ '?' ]
		ifNotNil: [ (aKilobytes / 1024) rounded printString , ' MB' ]
]

{ #category : 'instance creation' }
GtLWorkSessionResources class >> rss: anRssKilobytes disk: aDiskKilobytes at: aDateAndTime [
	^ self new
		setRss: anRssKilobytes
		disk: aDiskKilobytes
		at: aDateAndTime
]

{ #category : 'accessing' }
GtLWorkSessionResources >> diskKilobytes [
	^ diskKilobytes
]

{ #category : 'printing' }
GtLWorkSessionResources >> diskText [
	^ self class megabytesText: diskKilobytes
]

{ #category : 'accessing' }
GtLWorkSessionResources >> measuredAt [
	^ measuredAt
]

{ #category : 'printing' }
GtLWorkSessionResources >> printOn: aStream [
	aStream
		nextPutAll: 'memory ';
		nextPutAll: self rssText;
		nextPutAll: ' · disk ';
		nextPutAll: self diskText
]

{ #category : 'accessing' }
GtLWorkSessionResources >> rssKilobytes [
	^ rssKilobytes
]

{ #category : 'printing' }
GtLWorkSessionResources >> rssText [
	^ self class megabytesText: rssKilobytes
]

{ #category : 'initialization' }
GtLWorkSessionResources >> setRss: anRssKilobytes disk: aDiskKilobytes at: aDateAndTime [
	rssKilobytes := anRssKilobytes.
	diskKilobytes := aDiskKilobytes.
	measuredAt := aDateAndTime
]
