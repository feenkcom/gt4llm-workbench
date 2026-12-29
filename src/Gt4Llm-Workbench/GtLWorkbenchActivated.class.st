"
I am announced when a workbench is activated.

The workbench announces me on its own announcer, so that its open tools and cards clear a deactivation they show ({{gtClass:GtLWorkbenchDeactivated}}). {{gtClass:GtLWorkbenchEnablement}} also announces me, on its own announcer, when an image start activated the image's workbench, so that a Start card saved in a world, which still holds the workbench of an earlier start, rebinds to this one.
"
Class {
	#name : 'GtLWorkbenchActivated',
	#superclass : 'Announcement',
	#instVars : [
		'workbench'
	],
	#category : 'Gt4Llm-Workbench-Status',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Status'
}

{ #category : 'instance creation' }
GtLWorkbenchActivated class >> workbench: aWorkbench [
	^ self new setWorkbench: aWorkbench
]

{ #category : 'initialization' }
GtLWorkbenchActivated >> setWorkbench: aWorkbench [
	workbench := aWorkbench
]

{ #category : 'accessing' }
GtLWorkbenchActivated >> workbench [
	^ workbench
]
