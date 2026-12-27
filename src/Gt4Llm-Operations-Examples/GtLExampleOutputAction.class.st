"
I am an example action with step outputs: a port that later steps read and a secret token.

I bind a port, as a started image reports the ports it bound. My output boundPorts ({{gtMethod:GtLExampleOutputAction class>>#outputs}}) is a value a later step reads through an output reference; the token is a secret output, kept in memory and never written to the journal. When the port was bound already my check is satisfied and answers the outputs itself ({{gtMethod:GtLExampleOutputAction>>#checkIn:}}), so a later step still reads them when mine is skipped.

{{gtMethod:GtLOperationRunnerExamples>>#stepOutputsFeedLaterStepsAndSecretsStayOutOfTheJournal}} and {{gtMethod:GtLOperationRunnerExamples>>#aSatisfiedCheckAnswersTheOutputsOfASkippedStep}} use me.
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
	"The token is a secret output: no later step of a plan reads it through a reference."

	^ #('boundPorts')
]

{ #category : 'declaring' }
GtLExampleOutputAction class >> parameters [
	^ {GtLParameter named: #port kind: #integer}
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
GtLExampleOutputAction >> checkIn: aStep [
	"Satisfied when the port was bound already: the check answers the step's outputs, so a later step reads them when this one is skipped."

	^ (aStep host readJson: self boundFile)
		ifNil: [ GtLCheck needed: 'the port is not bound' ]
		ifNotNil: [ :aBound | GtLCheck satisfied: 'the port is bound already' outputs: (Dictionary new at: 'boundPorts' put: aBound; yourself) ]
]

{ #category : 'accessing' }
GtLExampleOutputAction >> label [
	^ 'Bind the MCP port'
]

{ #category : 'running' }
GtLExampleOutputAction >> performIn: aStep [
	aStep host writeJson: (Dictionary new at: 'mcp' put: (self at: #port); yourself) to: self boundFile.
	aStep output: 'boundPorts' put: (Dictionary new at: 'mcp' put: (self at: #port); yourself).
	aStep secretOutput: 'token' put: 'secret-token-123'
]
