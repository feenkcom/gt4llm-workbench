"
I am a canned processes service for examples that answers each short command by its arguments, as the example gives them.

With {{gtMethod:GtLListingProcesses>>#answer:toArguments:}} an example sets the output of one command line, such as a ps listing, and changes it between two calls, as when the system gave a pid to another process; any other command answers as in {{gtClass:GtLCannedProcesses}}. Used by {{gtClass:GtLWorkbenchTreeStopExamples}}, which read process groups and start times from such listings.
"
Class {
	#name : 'GtLListingProcesses',
	#superclass : 'GtLCannedProcesses',
	#instVars : [
		'outputs'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLListingProcesses >> answer: aString toArguments: theArguments [
	outputs ifNil: [ outputs := Dictionary new ].
	outputs at: (' ' join: theArguments) put: aString
]

{ #category : 'running' }
GtLListingProcesses >> cannedOutputOf: aCommand [
	^ (outputs ifNil: [ Dictionary new ])
		at: (' ' join: aCommand arguments)
		ifAbsent: [ super cannedOutputOf: aCommand ]
]
