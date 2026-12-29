"
I am the action of a {{gtClass:GtLExampleDaemonHook}} that gives an image the daemon's port again after a self-update.

The workbench image runs me when it resumes an image that restarted itself after a self-update.

The port is a literal of my record ({{gtMethod:GtLExampleGiveDaemonPortAction class>>#service:port:}}), the one the work session persisted, which the Resume plan read as a fact; so a port that changed after the plan was shown makes the plan stale. {{gtMethod:GtLExampleGiveDaemonPortAction>>#performIn:}} fails when the work session has no daemon service or its daemon never bound. Used by {{gtMethod:GtLLifecycleHookExamples>>#theResumeReadsTheDaemonPortAsAFact}} and the other daemon examples of {{gtClass:GtLLifecycleHookExamples}}.
"
Class {
	#name : 'GtLExampleGiveDaemonPortAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'declaring' }
GtLExampleGiveDaemonPortAction class >> jsonType [
	^ 'example.giveDaemonPort'
]

{ #category : 'declaring' }
GtLExampleGiveDaemonPortAction class >> parameters [
	^ {GtLActionParameter named: #service kind: #string.
		GtLActionParameter named: #port kind: #integer}
]

{ #category : 'instance creation' }
GtLExampleGiveDaemonPortAction class >> service: aName port: aPort [
	^ self
		with: (Dictionary new
				at: 'service' put: aName;
				at: 'port' put: aPort;
				yourself)
]

{ #category : 'accessing' }
GtLExampleGiveDaemonPortAction >> intent [
	^ 'the workbench-image-started daemon keeps running across the self-update; the restarted image gets the port the work session persisted again'
]

{ #category : 'accessing' }
GtLExampleGiveDaemonPortAction >> label [
	^ 'Give the restarted image the daemon port'
]

{ #category : 'running' }
GtLExampleGiveDaemonPortAction >> performIn: aContext [
	| aWorkSession aPort aResult |
	aWorkSession := self workSessionIn: aContext.
	(aWorkSession services anySatisfy: [ :each | each name = (self at: #service) ])
		ifFalse: [ self error: 'the work session has no daemon service' ].
	aPort := self at: #port.
	aPort ifNil: [ self error: 'the daemon has no bound port' ].
	aResult := aWorkSession imageController controlChannel
			evaluate: 'Smalltalk globals at: #DaemonPort put: ' , aPort printString.
	aResult isSuccess
		ifFalse: [ self
				error: 'the restarted image did not take the daemon port: ' , aResult errorText ].
	aContext message: 'the restarted image uses daemon port ' , aPort printString
]
