"
I am the chat holder of a transcript whose chat cannot be made: each build counts itself and fails ({{gtMethod:GtLFailingTranscriptChat>>#newChat}}), as a file that cannot be decoded would, so that an example sees the notice of the failure and that the builds stop after {{gtMethod:GtLTranscriptChat class>>#buildFailuresLimit}} failures ({{gtMethod:GtLTranscriptExamples>>#aChatWhoseBuildFailsSaysSoAndIsNotBuiltAgainWithoutEnd}}).
"
Class {
	#name : 'GtLFailingTranscriptChat',
	#superclass : 'GtLTranscriptChat',
	#instVars : [
		'builds'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLFailingTranscriptChat >> builds [
	^ builds ifNil: [ 0 ]
]

{ #category : 'building' }
GtLFailingTranscriptChat >> newChat [
	"Counts the build and fails, as the decoding of a broken file would."

	builds := (builds ifNil: [ 0 ]) + 1.
	^ self error: 'the transcript cannot be decoded'
]
