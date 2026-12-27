"
I am a synchronous scheduler for examples that records the name of each process the work would have run in.

I run operations and background work in the caller, as {{gtClass:GtLSynchronousScheduler}} does, and add to {{gtMethod:GtLRecordingScheduler>>#processNames}} the name of each operation's process and of each background process ({{gtMethod:GtLRecordingScheduler>>#newProcessFor:named:priority:}}), so an example sees which work the workbench would have forked. Used by {{gtClass:GtLWorkbenchContinueConversationExamples}} (the conversations of a profile are listed in the background) and {{gtClass:GtLWorkbenchStopAllExamples}}; {{gtClass:GtLDeferringScheduler}} subclasses me.
"
Class {
	#name : 'GtLRecordingScheduler',
	#superclass : 'GtLSynchronousScheduler',
	#instVars : [
		'processNames'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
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
