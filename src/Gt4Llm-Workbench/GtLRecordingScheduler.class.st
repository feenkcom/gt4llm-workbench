"
I run operations and background work inline like my superclass, and record the name of every background process that would have been forked: examples see in which process the work would run.
"
Class {
	#name : 'GtLRecordingScheduler',
	#superclass : 'GtLSynchronousScheduler',
	#instVars : [
		'processNames'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'scheduling' }
GtLRecordingScheduler >> newProcessFor: aBlock named: aName priority: aPriority [
	self processNames add: aName.
	^ nil
]

{ #category : 'accessing' }
GtLRecordingScheduler >> processNames [
	^ processNames ifNil: [ processNames := OrderedCollection new ]
]

{ #category : 'scheduling' }
GtLRecordingScheduler >> schedule: anOperation [
	self processNames add: 'GtL operation ' , anOperation label.
	^ super schedule: anOperation
]
