"
I am what one work session costs, as the monitor measured it: the resident memory of its image process and the disk used by its session folder (the installation included; agent folders are not counted).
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
