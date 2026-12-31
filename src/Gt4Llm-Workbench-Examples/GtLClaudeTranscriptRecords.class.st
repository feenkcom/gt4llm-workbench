"
I build the records of Claude Code transcripts for the workbench examples: each record is one JSON line, as Claude Code writes it in a session's file.

The examples write my lines to a transcript file of a work session, which the workbench reads as it reads a real one ({{gtClass:GtLTranscript}}, with gt4llm's session reading layer), and check what the Chat, the activity and the views make of them. The times agree with the examples' clock ({{gtMethod:GtLFakeClock class>>#utcStampAt:}}) in every time zone.

My main methods, grouped:
- Whole conversations: {{gtMethod:GtLClaudeTranscriptRecords>>#threeTurnsFrom:}} (a listing and a read answered in Markdown; a compile, a subagent and a failed Bash call answered with a code block; a third turn still running a tool), and two in literal JSON: twoTurnsTheSecondRunning and {{gtMethod:GtLClaudeTranscriptRecords>>#oneTurnWithASubAgentAndATitle}} (with an AI title and a record type the reader does not know).
- Single records, to build other conversations: {{gtMethod:GtLClaudeTranscriptRecords>>#user:at:}} (a prompt or tool results), {{gtMethod:GtLClaudeTranscriptRecords>>#assistant:content:context:output:at:}} (one record per content block, each repeating the message's usage, as Claude Code writes them), {{gtMethod:GtLClaudeTranscriptRecords>>#result:content:failed:at:}}, and the blocks text: and tool:id:input:.

Used by {{gtClass:GtLConversationTranscriptExamples}}, {{gtClass:GtLWorkSessionViewsExamples}}, {{gtClass:GtLWorkbenchAcpExamples}}, {{gtClass:GtLWorkbenchExamples}} (its {{gtMethod:GtLWorkbenchExamples>>#workSessionWithConversation}}, which many example classes share), {{gtClass:GtLWorkbenchContinueConversationExamples}}, {{gtClass:GtLWorkbenchOperationExamples}} and {{gtClass:GtLWorkbenchScripterExamples}}. A change to a record or a time can change the turns, states and token counts all of them check.
"
Class {
	#name : 'GtLClaudeTranscriptRecords',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'records' }
GtLClaudeTranscriptRecords >> assistant: aMessageId content: aBlock context: aContextSize output: anOutputCount at: aDateAndTime [
	"One record per content block, as Claude Code writes them; the records of a message repeat its usage."

	^ aBlock
		collect: [ :each | 
			self
				line: (OrderedDictionary new
						at: 'type' put: 'assistant';
						at: 'message'
							put: (OrderedDictionary new
									at: 'id' put: aMessageId;
									at: 'model' put: 'claude-opus-5-5';
									at: 'role' put: 'assistant';
									at: 'content' put: {each};
									at: 'usage'
										put: (OrderedDictionary new
												at: 'input_tokens' put: 3;
												at: 'cache_creation_input_tokens' put: 0;
												at: 'cache_read_input_tokens' put: aContextSize - 3;
												at: 'output_tokens' put: anOutputCount;
												yourself);
									yourself);
						yourself)
				at: aDateAndTime ]
]

{ #category : 'three turns' }
GtLClaudeTranscriptRecords >> firstAnswer [
	^ 'The folder holds a small sample project: a `README.md`, a `notes.txt` with two notes, and a `src/` folder with one Smalltalk file.

- **README.md** describes the project
- **notes.txt** has two notes
- **src/Sample.st** defines `Sample`

The README says that the folder is for checking the chat views of the Agent Workbench.'
]

{ #category : 'records' }
GtLClaudeTranscriptRecords >> line: aDictionary at: aDateAndTime [
	aDictionary at: 'timestamp' put: aDateAndTime asUTC printString.
	^ NeoJSONWriter toString: aDictionary
]

{ #category : 'literal records' }
GtLClaudeTranscriptRecords >> oneTurnWithASubAgentAndATitle [
	"Records as Claude Code writes them: a user prompt, an assistant message in two records with the same id and usage, a tool result, an AI title and a record type the reader does not know."

	^ {'{"type":"user","timestamp":"' , (GtLFakeClock utcStampAt: 0)
			, '","version":"2.1.334","message":{"role":"user","content":"Fix the debugger stack filter"}}'.
		'{"type":"assistant","timestamp":"' , (GtLFakeClock utcStampAt: 5)
			, '","message":{"id":"msg_1","model":"claude-opus-5-5","content":[{"type":"text","text":"Looking."}],"usage":{"input_tokens":10,"output_tokens":5,"cache_creation_input_tokens":1000,"cache_read_input_tokens":20000}}}'.
		'{"type":"assistant","timestamp":"' , (GtLFakeClock utcStampAt: 6)
			, '","message":{"id":"msg_1","model":"claude-opus-5-5","content":[{"type":"tool_use","name":"Agent","input":{"description":"Find the filter"}}],"usage":{"input_tokens":10,"output_tokens":5,"cache_creation_input_tokens":1000,"cache_read_input_tokens":20000}}}'.
		'{"type":"ai-title","aiTitle":"Debugger stack filter"}'.
		'{"type":"user","timestamp":"' , (GtLFakeClock utcStampAt: 60)
			, '","message":{"role":"user","content":[{"type":"tool_result","content":"done"}]}}'.
		'{"type":"api-request-shape","whatever":1}'}
]

{ #category : 'records' }
GtLClaudeTranscriptRecords >> result: aToolUseId content: aContent failed: aBoolean at: aDateAndTime [
	^ self
		user: {OrderedDictionary new
					at: 'type' put: 'tool_result';
					at: 'tool_use_id' put: aToolUseId;
					at: 'content' put: aContent;
					at: 'is_error' put: aBoolean;
					yourself}
		at: aDateAndTime
]

{ #category : 'three turns' }
GtLClaudeTranscriptRecords >> secondAnswer [
	^ 'Done:

```smalltalk
greeting
	^ ''Hello''
```

The example passes; `missing.txt` does not exist.'
]

{ #category : 'records' }
GtLClaudeTranscriptRecords >> text: aString [
	^ OrderedDictionary new
		at: 'type' put: 'text';
		at: 'text' put: aString;
		yourself
]

{ #category : 'three turns' }
GtLClaudeTranscriptRecords >> threeTurnsFrom: aDateAndTime [
	"Three turns as Claude Code writes them: a listing and a read answered in Markdown; a compile, a subagent and a failed Bash call answered with a code block; a third turn still running a Glob."

	| at |
	at := [ :aSecond | aDateAndTime + aSecond seconds ].
	^ Array
		streamContents: [ :aStream | 
			aStream
				nextPut: (self
						user: 'List the files in this folder, then read README if there is one, and reply in two short paragraphs with a Markdown list.'
						at: (at value: 0));
				nextPutAll: (self
						assistant: 'm1'
						content: {self text: 'I will list the files first.'.
								self
									tool: 'Bash'
									id: 't1'
									input: {'command' -> 'ls -la'.
											'description' -> 'List the files in the folder'} asOrderedDictionary}
						context: 16200
						output: 80
						at: (at value: 3));
				nextPut: (self
						result: 't1'
						content: 'README.md
notes.txt
src'
						failed: false
						at: (at value: 4));
				nextPutAll: (self
						assistant: 'm2'
						content: {self
									tool: 'Read'
									id: 't2'
									input: {'file_path' -> 'README.md'} asOrderedDictionary}
						context: 16500
						output: 60
						at: (at value: 6));
				nextPut: (self
						result: 't2'
						content: {self text: '# Sample project'}
						failed: false
						at: (at value: 7));
				nextPutAll: (self
						assistant: 'm3'
						content: {self text: self firstAnswer}
						context: 16900
						output: 140
						at: (at value: 12));
				nextPut: (self
						user: 'Compile Sample>>#greeting in the agent image and run its example.'
						at: (at value: 60));
				nextPutAll: (self
						assistant: 'm4'
						content: {self text: 'Compiling the method.'.
								self
									tool: 'mcp__gt-image__compileMethods'
									id: 't3'
									input: {'methods' -> #()} asOrderedDictionary}
						context: 18000
						output: 120
						at: (at value: 64));
				nextPut: (self
						result: 't3'
						content: {self text: 'compiled'}
						failed: false
						at: (at value: 66));
				nextPutAll: (self
						assistant: 'm5'
						content: {self
									tool: 'Task'
									id: 't4'
									input: {'description' -> 'Check the example'.
											'prompt' -> 'Run SampleExamples and report'} asOrderedDictionary}
						context: 18400
						output: 90
						at: (at value: 68));
				nextPut: (self
						result: 't4'
						content: {self text: '1 example, 1 success'}
						failed: false
						at: (at value: 95));
				nextPutAll: (self
						assistant: 'm6'
						content: {self
									tool: 'Bash'
									id: 't5'
									input: {'command' -> 'cat missing.txt'.
											'description' -> 'Read a missing file'} asOrderedDictionary}
						context: 19000
						output: 50
						at: (at value: 97));
				nextPut: (self
						result: 't5'
						content: 'cat: missing.txt: No such file or directory'
						failed: true
						at: (at value: 98));
				nextPutAll: (self
						assistant: 'm7'
						content: {self text: self secondAnswer}
						context: 19400
						output: 110
						at: (at value: 102));
				nextPut: (self user: 'Now summarise the session.' at: (at value: 180));
				nextPutAll: (self
						assistant: 'm8'
						content: {self
									tool: 'Glob'
									id: 't6'
									input: {'pattern' -> '**/*.st'} asOrderedDictionary}
						context: 19800
						output: 40
						at: (at value: 183)) ]
]

{ #category : 'records' }
GtLClaudeTranscriptRecords >> tool: aName id: anId input: aDictionary [
	^ OrderedDictionary new
		at: 'type' put: 'tool_use';
		at: 'id' put: anId;
		at: 'name' put: aName;
		at: 'input' put: aDictionary;
		yourself
]

{ #category : 'literal records' }
GtLClaudeTranscriptRecords >> twoTurnsTheSecondRunning [
	"Two turns as Claude Code writes them: the first with a text, a failed Bash call, an MCP call and the answer; the second still running its first tool call."

	^ {'{"type":"user","timestamp":"' , (GtLFakeClock utcStampAt: 0)
			, '","message":{"role":"user","content":"Fix the debugger stack filter"}}'.
		'{"type":"assistant","timestamp":"' , (GtLFakeClock utcStampAt: 5)
			, '","message":{"id":"m1","model":"claude-opus-5-5","content":[{"type":"text","text":"Looking at the filter."}],"usage":{"input_tokens":10,"output_tokens":5,"cache_creation_input_tokens":0,"cache_read_input_tokens":1000}}}'.
		'{"type":"assistant","timestamp":"' , (GtLFakeClock utcStampAt: 6)
			, '","message":{"id":"m1","model":"claude-opus-5-5","content":[{"type":"tool_use","id":"t1","name":"Bash","input":{"command":"ls src","description":"List the sources"}}],"usage":{"input_tokens":10,"output_tokens":5,"cache_creation_input_tokens":0,"cache_read_input_tokens":1000}}}'.
		'{"type":"user","timestamp":"' , (GtLFakeClock utcStampAt: 8)
			, '","message":{"role":"user","content":[{"type":"tool_result","tool_use_id":"t1","content":"No such file","is_error":true}]}}'.
		'{"type":"assistant","timestamp":"' , (GtLFakeClock utcStampAt: 10)
			, '","message":{"id":"m2","model":"claude-opus-5-5","content":[{"type":"tool_use","id":"t2","name":"mcp__gt-image__compileMethods","input":{"methods":[]}}],"usage":{"input_tokens":10,"output_tokens":5,"cache_creation_input_tokens":0,"cache_read_input_tokens":1000}}}'.
		'{"type":"user","timestamp":"' , (GtLFakeClock utcStampAt: 20)
			, '","message":{"role":"user","content":[{"type":"tool_result","tool_use_id":"t2","content":[{"type":"text","text":"compiled"}]}]}}'.
		'{"type":"assistant","timestamp":"' , (GtLFakeClock utcStampAt: 30)
			, '","message":{"id":"m3","model":"claude-opus-5-5","content":[{"type":"text","text":"Fixed: the filter now keeps the example frames."}],"usage":{"input_tokens":10,"output_tokens":5,"cache_creation_input_tokens":0,"cache_read_input_tokens":1000}}}'.
		'{"type":"user","timestamp":"' , (GtLFakeClock utcStampAt: 300)
			, '","message":{"role":"user","content":"Run the examples"}}'.
		'{"type":"assistant","timestamp":"' , (GtLFakeClock utcStampAt: 302)
			, '","message":{"id":"m4","model":"claude-opus-5-5","content":[{"type":"tool_use","id":"t3","name":"mcp__gt-image__examplesInClassesRun","input":{"classNames":["GtFooExamples"]}}],"usage":{"input_tokens":10,"output_tokens":5,"cache_creation_input_tokens":0,"cache_read_input_tokens":1000}}}'}
]

{ #category : 'records' }
GtLClaudeTranscriptRecords >> user: aContent at: aDateAndTime [
	^ self
		line: (OrderedDictionary new
				at: 'type' put: 'user';
				at: 'message'
					put: (OrderedDictionary new
							at: 'role' put: 'user';
							at: 'content' put: aContent;
							yourself);
				yourself)
		at: aDateAndTime
]
