"
I am the processes service of {{gtClass:GtLExampleOtherHost}}, the client-shaped second host of the examples.

I am the fake processes of the workbench examples ({{gtClass:GtLFakeWorkbenchProcesses}}) with a process id of my own for the workbench image ({{gtMethod:GtLExampleOtherProcesses class>>#processId}}), and I count how often I am asked for it ({{gtMethod:GtLExampleOtherProcesses>>#pidQuestions}}). So {{gtMethod:GtLWorkbenchHostExamples>>#everyIdOfTheCurrentProcessComesFromTheHost}} shows that the workbench asks its host for every id of the current process; {{gtMethod:GtLWorkbenchHostExamples>>#createAndLaunchOnAnotherHostWriteNoPosixScript}} also uses me.
"
Class {
	#name : 'GtLExampleOtherProcesses',
	#superclass : 'GtLFakeWorkbenchProcesses',
	#instVars : [
		'pidQuestions'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'constants' }
GtLExampleOtherProcesses class >> processId [
	^ 70001
]

{ #category : 'processes' }
GtLExampleOtherProcesses >> currentProcessId [
	pidQuestions := self pidQuestions + 1.
	^ self class processId
]

{ #category : 'startup script' }
GtLExampleOtherProcesses >> currentProcessIdSource [
	^ self class processId printString
]

{ #category : 'accessing' }
GtLExampleOtherProcesses >> pidQuestions [
	^ pidQuestions ifNil: [ 0 ]
]

{ #category : 'processes' }
GtLExampleOtherProcesses >> startTimeOf: aPid [
	aPid = self class processId ifTrue: [ ^ 'started on the other host' ].
	^ super startTimeOf: aPid
]
