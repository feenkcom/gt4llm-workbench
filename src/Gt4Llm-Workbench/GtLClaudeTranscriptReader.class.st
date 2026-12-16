"
I read a Claude Code transcript (projects/<slug>/<id>.jsonl) into a GtLAgentActivity through its agent-neutral messages: Claude Code's user, assistant and tool result records, its interrupt texts, and its usage, counted once per message id (seenMessageIds) although each content block of a message repeats it.
"
Class {
	#name : 'GtLClaudeTranscriptReader',
	#superclass : 'GtLAgentTranscriptReader',
	#instVars : [
		'seenMessageIds'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'accessing' }
GtLClaudeTranscriptReader class >> commandTagNames [
	"The tags of the record Claude Code writes when the user types a slash command: it starts with one of them."

	^ #('command-name' 'command-message')
]

{ #category : 'accessing' }
GtLClaudeTranscriptReader class >> injectedTagNames [
	"The tags Claude Code puts around the user texts it writes itself: the output of a local command, the shell mode's input and output, reminders, hook output, notifications."

	^ #('local-command-stdout' 'local-command-stderr' 'local-command-caveat' 'command-message' 'command-name' 'command-args' 'bash-input' 'bash-stdout' 'bash-stderr' 'system-reminder' 'user-prompt-submit-hook' 'task-notification')
]

{ #category : 'accessing' }
GtLClaudeTranscriptReader class >> localCommandOutputTagNames [
	"The tags of what a command Claude Code runs itself, without the model, writes (/model, /cost): its output follows the command's record, and no answer of the agent."

	^ #('local-command-stdout' 'local-command-stderr')
]

{ #category : 'reading' }
GtLClaudeTranscriptReader >> addUsage: aUsage model: aModel to: anActivity [
	"The usage of one Claude Code message; its context is what the message read."

	| theCounts |
	theCounts := OrderedDictionary new.
	{'input' -> 'input_tokens'.
		'output' -> 'output_tokens'.
		'cacheCreation' -> 'cache_creation_input_tokens'.
		'cacheRead' -> 'cache_read_input_tokens'}
		do: [ :each | theCounts at: each key put: (aUsage at: each value ifAbsent: [ 0 ]) ].
	anActivity
		addTokens: theCounts
		model: aModel
		contextSize: (theCounts at: 'input') + (theCounts at: 'cacheCreation')
				+ (theCounts at: 'cacheRead')
]

{ #category : 'reading' }
GtLClaudeTranscriptReader >> addUserText: aString to: anActivity [
	"A text of the user: an interrupt of the current turn, a slash command the user typed (its prompt is the command, commandOf:), the output of a command Claude Code ran itself (localCommandOutputTagNames: that command was no turn), what Claude Code injects in tags of its own (isInjectedText:), or a prompt, also one that starts with a tag the user typed or pasted."

	(self isInterruptText: aString) ifTrue: [ ^ anActivity noteTurnInterrupted ].
	(self commandOf: aString)
		ifNotNil: [ :aCommand | ^ anActivity addCommand: aCommand ].
	(self class localCommandOutputTagNames
		includes: (self leadingTagNameOf: aString))
		ifTrue: [ ^ anActivity noteLocalCommand ].
	(self isInjectedText: aString) ifTrue: [ ^ self ].
	anActivity addPrompt: aString
]

{ #category : 'private' }
GtLClaudeTranscriptReader >> commandOf: aString [
	"The slash command, with its arguments, of the record Claude Code writes when the user types one (<command-name>/review</command-name> <command-args>…</command-args>), or nil. Only a text that starts with a command tag (commandTagNames) is one: a prompt that quotes the tags stays the user's prompt."

	| aName theArguments |
	(self class commandTagNames includes: (self leadingTagNameOf: aString))
		ifFalse: [ ^ nil ].
	aName := (self textOf: 'command-name' in: aString) ifNil: [ ^ nil ].
	theArguments := (self textOf: 'command-args' in: aString) ifNil: [ '' ].
	^ theArguments isEmpty
		ifTrue: [ aName ]
		ifFalse: [ aName , ' ' , theArguments ]
]

{ #category : 'reading' }
GtLClaudeTranscriptReader >> consumeAssistant: aRecord into: anActivity [
	"Claude Code writes one record per content block; the records of one message share its id and repeat its usage, so the usage counts once per id. A side chain is a sub-agent's: only its tokens count."

	| aMessage |
	aMessage := aRecord at: 'message' ifAbsent: [ ^ self ].
	(seenMessageIds includes: (aMessage at: 'id' ifAbsent: [ nil ]))
		ifFalse: [ seenMessageIds add: (aMessage at: 'id' ifAbsent: [ anActivity recordCount ]).
			aMessage
				at: 'usage'
				ifPresent: [ :aUsage | 
					self
						addUsage: aUsage
						model: (aMessage at: 'model' ifAbsent: [ 'unknown' ])
						to: anActivity ] ].
	(aRecord at: 'isSidechain' ifAbsent: [ false ]) = true ifTrue: [ ^ self ].
	anActivity noteTurnActivity.
	((aMessage at: 'content' ifAbsent: [ #() ]) ifNil: [ #() ])
		do: [ :each | 
			each isDictionary
				ifTrue: [ (each at: 'type' ifAbsent: [ nil ]) = 'tool_use'
						ifTrue: [ anActivity
								addToolCall: ((GtLAgentToolCall fromDictionary: each)
										startedAt: anActivity lastActivity;
										workSession: anActivity workSession;
										yourself) ].
					(each at: 'type' ifAbsent: [ nil ]) = 'text'
						ifTrue: [ anActivity addAnswerText: (each at: 'text' ifAbsent: [ '' ]) ] ] ]
]

{ #category : 'reading' }
GtLClaudeTranscriptReader >> consumeRecord: aRecord into: anActivity [
	anActivity noteRecordAt: (aRecord at: 'timestamp' ifAbsent: [ nil ]).
	aRecord
		at: 'version'
		ifPresent: [ :aString | anActivity agentVersion: aString ].
	aRecord
		at: 'customTitle'
		ifPresent: [ :aString | anActivity customTitle: aString ].
	aRecord at: 'aiTitle' ifPresent: [ :aString | anActivity aiTitle: aString ].
	aRecord
		at: 'agentColor'
		ifPresent: [ :aString | anActivity agentColor: aString ].
	(aRecord at: 'type' ifAbsent: [ nil ]) = 'user'
		ifTrue: [ ^ self consumeUser: aRecord into: anActivity ].
	(aRecord at: 'type' ifAbsent: [ nil ]) = 'assistant'
		ifTrue: [ ^ self consumeAssistant: aRecord into: anActivity ]
]

{ #category : 'reading' }
GtLClaudeTranscriptReader >> consumeUser: aRecord into: anActivity [
	"A record Claude Code marks as its own (isMeta), or the summary it writes when it compacts the conversation (isCompactSummary, /compact or when the context is full), is no text of the user."

	| aContent |
	((aRecord at: 'isMeta' ifAbsent: [ false ]) = true
		or: [ (aRecord at: 'isCompactSummary' ifAbsent: [ false ]) = true ])
		ifTrue: [ ^ self ].
	aContent := (aRecord at: 'message' ifAbsent: [ Dictionary new ])
			at: 'content'
			ifAbsent: [ nil ].
	aContent isString ifTrue: [ ^ self addUserText: aContent to: anActivity ].
	(aContent ifNil: [ #() ])
		do: [ :each | 
			(each at: 'type' ifAbsent: [ nil ]) = 'tool_result'
				ifTrue: [ anActivity
						endToolCallWithId: (each at: 'tool_use_id' ifAbsent: [ nil ])
						result: (each at: 'content' ifAbsent: [ '' ])
						failed: (each at: 'is_error' ifAbsent: [ false ]).
					(self isInterruptContent: (each at: 'content' ifAbsent: [ nil ]))
						ifTrue: [ anActivity noteTurnInterrupted ] ].
			(each at: 'type' ifAbsent: [ nil ]) = 'text'
				ifTrue: [ self addUserText: (each at: 'text' ifAbsent: [ '' ]) to: anActivity ] ]
]

{ #category : 'private' }
GtLClaudeTranscriptReader >> isInjectedText: aString [
	"Whether a user text is what Claude Code injects, not a prompt: it starts with one of its own tags (injectedTagNames), such as a command's output or a reminder."

	^ self class injectedTagNames includes: (self leadingTagNameOf: aString)
]

{ #category : 'private' }
GtLClaudeTranscriptReader >> isInterruptContent: aContent [
	"A tool result's content, a text or text blocks, that records an interrupt."

	aContent isString ifTrue: [ ^ self isInterruptText: aContent ].
	^ aContent isArray
		and: [ aContent
				anySatisfy: [ :each | 
					each isDictionary
						and: [ (each at: 'type' ifAbsent: [ nil ]) = 'text'
								and: [ self isInterruptText: (each at: 'text' ifAbsent: [ nil ]) ] ] ] ]
]

{ #category : 'private' }
GtLClaudeTranscriptReader >> isInterruptText: aString [
	"Claude Code records an interrupt as a user text, '[Request interrupted by user]', or '[Request interrupted by user for tool use]' when a tool call was running."

	^ aString isString and: [ aString beginsWith: '[Request interrupted by user' ]
]

{ #category : 'private' }
GtLClaudeTranscriptReader >> leadingTagNameOf: aString [
	"The name of the tag aString starts with, after blanks, or nil."

	| aText |
	aText := aString trimLeft.
	(aText notEmpty and: [ aText first = $< ]) ifFalse: [ ^ nil ].
	^ (aText allButFirst copyUpTo: $>) copyUpTo: Character space
]

{ #category : 'initialization' }
GtLClaudeTranscriptReader >> reset [
	super reset.
	seenMessageIds := Set new
]

{ #category : 'accessing' }
GtLClaudeTranscriptReader >> seenMessageIds [
	^ seenMessageIds
]

{ #category : 'private' }
GtLClaudeTranscriptReader >> textOf: aTagName in: aString [
	"The trimmed text between <aTagName> and </aTagName> in aString, or nil."

	| aStart anEnd |
	aStart := aString indexOfSubCollection: '<' , aTagName , '>'.
	aStart = 0 ifTrue: [ ^ nil ].
	aStart := aStart + aTagName size + 2.
	anEnd := aString indexOfSubCollection: '</' , aTagName , '>' startingAt: aStart.
	anEnd = 0 ifTrue: [ ^ nil ].
	^ (aString copyFrom: aStart to: anEnd - 1) trimBoth
]
