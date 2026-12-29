"
I am a scheduler for examples that holds back background work until the example lets it run.

Like {{gtClass:GtLRecordingScheduler}} I run operations at once and record the background processes, but the work of a background process waits until {{gtMethod:GtLDeferringScheduler>>#runPending}}: the process I answer from {{gtMethod:GtLDeferringScheduler>>#backgroundProcessFor:named:}} does nothing. So an example acts while a background read or probe is still to run, as a user who clicks Refresh during a read. Used by {{gtClass:GtLWorkbenchContinueConversationExamples}}, {{gtClass:GtLWorkbenchEnablementExamples}} and {{gtClass:GtLWorkbenchRequestExamples}}.
"
Class {
	#name : 'GtLDeferringScheduler',
	#superclass : 'GtLRecordingScheduler',
	#instVars : [
		'pendingBlocks'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'scheduling' }
GtLDeferringScheduler >> backgroundProcessFor: aBlock named: aName [
	"The caller resumes the process I answer; it does nothing, and the work waits for runPending."

	super backgroundProcessFor: aBlock named: aName.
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
