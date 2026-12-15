"
I record background processes like my superclass but keep their work until runPending, so that an example can act while a background read is still running, as a user clicks Refresh during a read.
"
Class {
	#name : 'GtLDeferringScheduler',
	#superclass : 'GtLRecordingScheduler',
	#instVars : [
		'pendingBlocks'
	],
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'scheduling' }
GtLDeferringScheduler >> newProcessFor: aBlock named: aName priority: aPriority [
	"The caller resumes the process I answer; it does nothing, and the work waits for runPending."

	super
		newProcessFor: aBlock
		named: aName
		priority: aPriority.
	self pendingBlocks add: aBlock.
	^ [  ] newProcess
]

{ #category : 'accessing' }
GtLDeferringScheduler >> pendingBlocks [
	^ pendingBlocks ifNil: [ pendingBlocks := OrderedCollection new ]
]

{ #category : 'scheduling' }
GtLDeferringScheduler >> runPending [
	[ self pendingBlocks notEmpty ]
		whileTrue: [ self pendingBlocks removeFirst value ]
]
