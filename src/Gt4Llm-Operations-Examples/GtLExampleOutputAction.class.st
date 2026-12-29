"
I am an example action with step outputs: a port that later steps read.

I bind a port, as a started image reports the ports it bound. My output boundPorts ({{gtMethod:GtLExampleOutputAction class>>#outputs}}) is a value a later step reads through an output reference. When the port was bound already my check is satisfied and answers the outputs itself ({{gtMethod:GtLExampleOutputAction>>#checkIn:}}), so a later step still reads them when mine is skipped.

{{gtMethod:GtLOperationRunnerExamples>>#stepOutputsFeedLaterStepsThroughTheJournal}} and {{gtMethod:GtLOperationRunnerExamples>>#aSatisfiedCheckAnswersTheOutputsOfASkippedStep}} use me.
"
Class {
	#name : 'GtLExampleOutputAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'declaring' }
GtLExampleOutputAction class >> jsonType [
	^ 'example.bindPort'
]

{ #category : 'declaring' }
GtLExampleOutputAction class >> outputs [
	^ #('boundPorts')
]

{ #category : 'declaring' }
GtLExampleOutputAction class >> parameters [
	^ {GtLActionParameter named: #port kind: #integer}
]

{ #category : 'instance creation' }
GtLExampleOutputAction class >> port: anInteger [
	^ self with: {#port -> anInteger} asDictionary
]

{ #category : 'accessing' }
GtLExampleOutputAction >> boundFile [
	^ GtLLocation root: 'images' path: 'bound-' , (self at: #port) printString , '.json'
]

{ #category : 'running' }
GtLExampleOutputAction >> checkIn: aContext [
	"Satisfied when the port was bound already: the check answers the step's outputs, so a later step reads them when this one is skipped."

	^ (aContext host readJson: self boundFile)
		ifNil: [ GtLCheckResult needed: 'the port is not bound' ]
		ifNotNil: [ :aBound | 
			GtLCheckResult
				satisfied: 'the port is bound already'
				outputs: (Dictionary new
						at: 'boundPorts' put: aBound;
						yourself) ]
]

{ #category : 'accessing' }
GtLExampleOutputAction >> label [
	^ 'Bind the MCP port'
]

{ #category : 'running' }
GtLExampleOutputAction >> performIn: aContext [
	aContext host
		writeJson: (Dictionary new
				at: 'mcp' put: (self at: #port);
				yourself)
		to: self boundFile.
	aContext
		output: 'boundPorts'
		put: (Dictionary new
				at: 'mcp' put: (self at: #port);
				yourself)
]
