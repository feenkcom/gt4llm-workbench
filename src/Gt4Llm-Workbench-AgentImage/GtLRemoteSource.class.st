"
I build the source text of one message the workbench image sends to an object of an agent image: a receiver, a literal selector and arguments ({{gtMethod:GtLRemoteSource class>>#to:send:with:}}).

The receiver is source text, a global or a chain of unary sends (`GtLAgentImageStartup current watchdog`), or an expression. An argument is printed as a literal; a value that is no literal goes as the expression that makes it in the agent image ({{gtMethod:GtLRemoteSource class>>#expression:}}, a `Color fromHexString:` of a tint, a `DateAndTime fromString:` of a time), written in parentheses; any other object is refused with the reason ({{gtMethod:GtLRemoteSource class>>#print:on:}}). The message that carries data is built by me, so its selector is a literal and its arguments are escaped; the statements around it (an ifNotNil:, a fork) are written by the remote method itself.

Every source the workbench image sends is a class-side method of the class that answers it, in its protocol remote (such as {{gtMethod:GtLAcpSessionDriver class>>#stateOfSource:}} or {{gtMethod:GtLAgentImageStartup class>>#resumeRestoredProcessesSource}}), so the senders of a selector find its remote callers too. Only the envelopes of a source stay with the control channel's caller: {{gtMethod:GtLWorkSessionImageController class>>#plainValueSourceOf:}} and {{gtMethod:GtLWorkSessionImageController class>>#textSourceOf:}}. {{gtClass:GtLRemoteSourceExamples}} checks that every source names only what an agent image has, and that no other method of the workbench image writes a source.
"
Class {
	#name : 'GtLRemoteSource',
	#superclass : 'Object',
	#instVars : [
		'text'
	],
	#category : 'Gt4Llm-Workbench-AgentImage-Image',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Image'
}

{ #category : 'building' }
GtLRemoteSource class >> expression: aSourceText [
	"A value that is no literal, as the source that makes it in the agent image (Color fromHexString: ...), for an argument or a receiver of to:send:with:, where it goes in parentheses."

	^ self new setText: aSourceText
]

{ #category : 'private' }
GtLRemoteSource class >> isReceiverText: aString [
	"A global, a variable, or unary sends to one: a text that a message can follow without parentheses."

	| aNode |
	aNode := [ RBParser parseExpression: aString ]
			on: Error
			do: [ :anError | ^ false ].
	[ aNode isMessage and: [ aNode isUnary ] ]
		whileTrue: [ aNode := aNode receiver ].
	^ aNode isVariable
]

{ #category : 'private' }
GtLRemoteSource class >> print: anArgument on: aStream [
	"A literal is written as itself, an expression in parentheses. Any other object is refused: the agent image could not read it back."

	anArgument isLiteral ifTrue: [ ^ aStream print: anArgument ].
	anArgument class == self
		ifFalse: [ ^ self
				error: anArgument printString
						, ' is no literal: an argument of a remote source is a literal, or the expression that makes the value in the agent image (GtLRemoteSource expression:)' ].
	aStream print: anArgument
]

{ #category : 'building' }
GtLRemoteSource class >> to: aReceiver send: aSelector with: theArguments [
	"The source of aReceiver sent aSelector with theArguments. aReceiver is the text of the receiver (a global, a variable of the source, or a chain of unary sends to one, such as GtLAgentImageStartup current watchdog) or an expression; a receiver text of another form is refused, since the message would join it (isReceiverText:). Each argument is a literal (a string, a number, a symbol, a boolean, nil or an Array of them) or an expression."

	aSelector numArgs = theArguments size
		ifFalse: [ ^ self
				error: aSelector printString , ' takes ' , aSelector numArgs printString , ' arguments' ].
	(aReceiver isString and: [ (self isReceiverText: aReceiver) not ])
		ifTrue: [ ^ self
				error: aReceiver printString
						, ' is no receiver text: a global, a variable or unary sends to one; give another receiver as an expression (GtLRemoteSource expression:)' ].
	^ String
		streamContents: [ :aStream | 
			aReceiver isString
				ifTrue: [ aStream nextPutAll: aReceiver ]
				ifFalse: [ self print: aReceiver on: aStream ].
			theArguments
				ifEmpty: [ aStream
						space;
						nextPutAll: aSelector ]
				ifNotEmpty: [ aSelector keywords
						with: theArguments
						do: [ :aKeyword :anArgument | 
							aStream
								space;
								nextPutAll: aKeyword;
								space.
							self print: anArgument on: aStream ] ] ]
]

{ #category : 'printing' }
GtLRemoteSource >> printOn: aStream [
	aStream
		nextPut: $(;
		nextPutAll: text;
		nextPut: $)
]

{ #category : 'initialization' }
GtLRemoteSource >> setText: aString [
	text := aString
]

{ #category : 'accessing' }
GtLRemoteSource >> text [
	^ text
]
