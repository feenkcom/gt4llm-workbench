"
I am fake processes whose clone fails half way, as cp does when the volume fills up.

While I fail (until {{gtMethod:GtLExampleFailingCloneProcesses>>#stopFailing}}), a clone command copies only its first entry and ends with exit code 1; any other long command, and a clone once I stopped failing, runs as {{gtClass:GtLFakeProcesses}} plays it. {{gtMethod:GtLInstallReleaseRepairExamples>>#aFailedCopyIsUndoneThroughItsMarkerAndDoneAgain}} uses me.
"
Class {
	#name : 'GtLExampleFailingCloneProcesses',
	#superclass : 'GtLFakeProcesses',
	#instVars : [
		'failing'
	],
	#category : 'Gt4Llm-Operations-Images-Examples-Support',
	#package : 'Gt4Llm-Operations-Images-Examples',
	#tag : 'Support'
}

{ #category : 'processes' }
GtLExampleFailingCloneProcesses >> basicStartLong: aCommand exitCodeFile: anExitFile [
	| anIdentity theArguments aTarget |
	(failing ~= false and: [ aCommand executable = '/bin/cp' ])
		ifFalse: [ ^ super basicStartLong: aCommand exitCodeFile: anExitFile ].
	anIdentity := self basicSpawnDetached: aCommand.
	theArguments := aCommand arguments.
	aTarget := self host fileSystem referenceTo: theArguments last.
	(self host fileSystem
		referenceTo: (theArguments at: (theArguments indexOf: '-R') + 1))
		in: [ :aSource | aSource copyAllTo: aTarget / aSource basename ].
	anExitFile
		ensureDelete;
		writeStreamDo: [ :aStream | aStream print: 1 ].
	^ anIdentity
]

{ #category : 'scripting' }
GtLExampleFailingCloneProcesses >> stopFailing [
	failing := false
]
