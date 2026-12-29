"
I test how the MCP servers of a run reach the agent ({{gtClass:GtLMcpDelivery}}), in Terminal and through ACP, and HTTP servers with a headers helper.

My examples cover:
- the choice: the MCP servers section of the New session form offers the deliveries of the agent kind (for Claude Code the strict run file by default), the same ones in both run modes ({{gtMethod:GtLWorkbenchMcpDeliveryExamples>>#eachOfferedDeliveryIsTakenAndNoOther}}); a delivery the workbench does not offer, or one of another agent, is refused;
- the run's file: it is strict by default, also for a record of an agent kind that names no delivery ({{gtMethod:GtLWorkbenchMcpDeliveryExamples>>#strictDeliveryIsTheDefaultOfOlderSpecs}}), and {{gtClass:GtLRunMcpDelivery}} gives it without `--strict-mcp-config`;
- the agent folder's .mcp.json ({{gtClass:GtLFolderMcpDelivery}}): the launch passes no MCP flag and no server in the ACP request, leaves the agent image's server to the image, and writes the run's other servers again ({{gtMethod:GtLWorkbenchMcpDeliveryExamples>>#folderDeliveryPassesNoMcpFlagAndWritesTheFolder}});
- the folder's own: a server the folder sets itself is kept, Delete leaves the user's folder as it was, and two work sessions on one folder need server names with their port;
- the headers helper of an {{gtClass:GtLHttpMcpServer}}: it is in the run's MCP configuration, and refused through ACP unless the folder's .mcp.json carries it ({{gtMethod:GtLWorkbenchMcpDeliveryExamples>>#headersHelperReachesTheMcpConfiguration}}).

They run on memory workbenches with fakes: no real agent or image; the ACP examples use the fake npm and agent image of {{gtClass:GtLWorkbenchAcpExamples}}.

The example below answers one row per agent and run mode (the request edit that chooses them): the deliveries the form offers, those the request takes, and the label of the default.

{{gtExample:GtLWorkbenchMcpDeliveryExamples>>#eachOfferedDeliveryIsTakenAndNoOther|codeExpanded=false|previewExpanded=true|previewHeight=200}}
"
Class {
	#name : 'GtLWorkbenchMcpDeliveryExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Agent',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Agent'
}

{ #category : 'examples' }
GtLWorkbenchMcpDeliveryExamples >> aLaunchLeavesTheServerOfTheAgentImageToTheImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 agent-workbench/request-9.18 the agent image writes its MCP server into the folder''s .mcp.json, and a launch of the folder delivery writes none of it: after the user removed it, the launch does not write it back but says the agent starts without it, and the row shows the Agent configuration problem; a URL the user changed stays'>
	| aWorkSession aFile aJson anOperation |
	aWorkSession := self folderDeliveryPassesNoMcpFlagAndWritesTheFolder.
	aFile := aWorkSession agentFolder directory / '.mcp.json'.
	aJson := GtLCanonicalJson readFile: aFile.
	(aJson at: 'mcpServers') removeKey: 'gtoolkit'.
	GtLCanonicalJson write: aJson toFile: aFile.
	self assert: aWorkSession stopAgent isDone.
	anOperation := aWorkSession
			launch: (GtLAgentLaunch newConversationWith: 'Next task').
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: ((self folderJsonOf: aWorkSession at: '.mcp.json') at: 'mcpServers') isEmpty.
	self
		assert: ((GtLWorkbenchExamples new prepareLaunchMessageOf: aWorkSession)
				includesSubstring: 'the agent starts without the workbench''s configuration: the agent folder''s .mcp.json has no MCP server gtoolkit').
	self
		assert: aWorkSession problems notes asArray
		equals: #('Agent configuration: the agent folder''s .mcp.json has no MCP server gtoolkit: the agent image did not write it').
	aJson := GtLCanonicalJson readFile: aFile.
	(aJson at: 'mcpServers')
		at: 'gtoolkit'
		put: (GtLWorkbenchExamples new httpEntryAt: 'http://127.0.0.1:8399/').
	GtLCanonicalJson write: aJson toFile: aFile.
	self assert: aWorkSession problems notes isEmpty.
	self assert: aWorkSession stopAgent isDone.
	self
		assert: (aWorkSession launch: (GtLAgentLaunch newConversationWith: 'Third task')) isDone.
	self
		assert: (((self folderJsonOf: aWorkSession at: '.mcp.json') at: 'mcpServers')
				at: 'gtoolkit')
		equals: (GtLWorkbenchExamples new httpEntryAt: 'http://127.0.0.1:8399/').
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchMcpDeliveryExamples >> aLaunchStartsFromTheManifestOnDisk [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 agent-workbench/request-9.5 a launch of the folder delivery writes from the agent folder''s manifest as it is on disk: what another writer saved since the work session read it (here a worker export through another GtLAgentFolder) stays, and the Manifest view shows both groups and the agent image''s record, which holds its MCP server'>
	| aWorkSession anOther anEntry theRows |
	aWorkSession := self folderDeliveryPassesNoMcpFlagAndWritesTheFolder.
	aWorkSession agentFolder manifest.
	anOther := GtLAgentFolder directory: aWorkSession agentFolder directory.
	anEntry := GtLClaudeSettingsListEntry
			inFile: GtLClaudeSettingsEntry localFile
			keys: #('permissions' 'allow')
			value: #('mcp__worker_8302__*')
			from: 'an example export'.
	anOther
		updateManifest: [ (anOther groupNamed: 'workers') writeSettingsEntries: {anEntry} ].
	self assert: aWorkSession stopAgent isDone.
	self
		assert: (aWorkSession launch: (GtLAgentLaunch newConversationWith: 'Next task')) isDone.
	self
		assert: (GtLAgentFolder directory: aWorkSession agentFolder directory) groupNames asSet
		equals: {'workers'} asSet.
	self
		assert: (((self folderJsonOf: aWorkSession at: '.claude/settings.local.json')
				at: 'permissions') at: 'allow') asArray
		equals: #('mcp__worker_8302__*').
	theRows := (aWorkSession agentFolder manifestRows collect: [ :each | each key ])
			asArray.
	self
		assert: (theRows includes: 'workers: list .claude/settings.local.json permissions.allow').
	self
		assert: (theRows
				includes: aWorkSession name , '/workbench: key .mcp.json mcpServers.gtoolkit').
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchMcpDeliveryExamples >> acpOffersTheDeliveriesOfATerminal [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 through ACP Claude Code is offered the deliveries of a terminal: strict asks claude-agent-acp for strictMcpConfig in the Claude Code options, the run file without strict lets the adapter load the folder''s .mcp.json and the user''s servers too (checked live), and a note under them says which'>
	| anAcp aWorkbench aRequest aScripter |
	anAcp := GtLWorkbenchAcpExamples new.
	aWorkbench := anAcp workbenchWithNpm: #installs.
	aRequest := anAcp acpRequestIn: aWorkbench.
	aRequest useClaudeThroughAcp.
	aScripter := GtLWorkbenchRequestFormExamples new scripterOnFormOf: aRequest.
	self
		assert: ((aScripter element query // #'mcp-delivery' // BrToggle) all
				collect: [ :each | each id asSymbol ]) asArray
		equals: #(#'mcp-delivery-strictRunFile' #'mcp-delivery-runFile' #'mcp-delivery-agentFolder').
	self
		assert: (aScripter element query // #'mcp-delivery-strictRunFile') anyOne isActivated.
	self
		assert: (aScripter element query // #'mcp-delivery-note') anyOne text asString
		equals: 'through ACP the run is strict when the agent image''s gt4llm can pass Claude Code options to claude-agent-acp; otherwise your own Claude MCP servers also reach the agent'.
	GtLWorkbenchRequestFormExamples new
		click: #'mcp-delivery-runFile'
		in: aScripter.
	self assert: aRequest mcpDelivery class equals: GtLRunMcpDelivery.
	self
		assert: (aScripter element query // #'mcp-delivery-note') anyOne text asString
		equals: 'through ACP the adapter also loads the folder''s .mcp.json and the user''s servers'.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchMcpDeliveryExamples >> claudeSpecDoesNotReadADeliveryOfCodex [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.3 a Claude Code spec whose MCP delivery is one of Codex does not take it: the delivery stays a problem that says whose it is'>
	| aKind |
	aKind := GtLClaudeCodeAgentKind new.
	aKind
		readSpecParameters: (Dictionary new
				at: 'mcpDelivery'
					put: (Dictionary new
							at: 'type' put: 'codexConfig';
							yourself);
				yourself).
	self assert: aKind mcpDelivery isResolved not.
	self
		assert: (aKind mcpDelivery problemsFor: nil) asArray
		equals: #('mcpDelivery ''codexConfig'' cannot be read: it is a delivery of Codex, not of Claude Code').
	^ aKind
]

{ #category : 'fixtures' }
GtLWorkbenchMcpDeliveryExamples >> create: aRequest [
	^ GtLWorkbenchClaudeSettingsExamples new create: aRequest
]

{ #category : 'examples' }
GtLWorkbenchMcpDeliveryExamples >> deliveryIsAChoiceOfTheMcpSection [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 the MCP servers section of the New session form chooses how Claude Code gets the servers, one toggle per registered delivery, the strict run file active by default; a click changes the request, the notes say what the folder delivery does, the HTTP editor has a field for the headers helper, and the section''s summary names a delivery other than the strict default'>
	| aRequest aScripter aForm |
	aRequest := GtLWorkbenchExamples new
			requestIn: GtLWorkbenchExamples new memoryWorkbench.
	aScripter := GtLWorkbenchRequestFormExamples new scripterOnFormOf: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self
		assert: ((aScripter element query // #'mcp-delivery' // BrToggle) all
				collect: [ :each | each id asSymbol ]) asArray
		equals: #(#'mcp-delivery-strictRunFile' #'mcp-delivery-runFile' #'mcp-delivery-agentFolder').
	self
		assert: (aScripter element query // #'mcp-delivery-strictRunFile') anyOne isActivated.
	GtLWorkbenchRequestFormExamples new
		click: #'mcp-delivery-agentFolder'
		in: aScripter.
	self assert: aRequest mcpDelivery class equals: GtLFolderMcpDelivery.
	self
		assert: ((aForm summaryOf: #mcp) endsWith: ' · The agent folder''s .mcp.json').
	self
		assert: (aScripter element query // #'mcp-delivery-agentFolder') anyOne isActivated.
	self
		assert: (aForm noteTexts
				anySatisfy: [ :each | 
					each
						includesSubstring: 'the agent gets its MCP servers from the agent folder''s .mcp.json' ]).
	GtLWorkbenchRequestFormExamples new addMcpServer: #http in: aScripter.
	self
		assert: (aScripter element query // #'mcp-editor-headersHelperText') all size
		equals: 1.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchMcpDeliveryExamples >> deliveryTheWorkbenchDoesNotOfferIsRefused [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.3 a delivery of the agent kind that the workbench does not offer (a class that exists for the examples only) is refused by the request as the New session form does not show it, and taken on a workbench that offers it'>
	| aRequest anOfferingRequest |
	aRequest := GtLWorkbenchExamples new request.
	self
		assert: ((aRequest offeredChoicesOf: #mcpDelivery) collect: [ :each | each key ])
				asArray
		equals: #(#strictRunFile #runFile #agentFolder).
	aRequest useMcpDeliveryChoice: #exampleClient.
	self
		assert: aRequest lastRefusal text
		equals: 'no MCP delivery is offered as exampleClient: choose one of strictRunFile, runFile, agentFolder'.
	self assert: aRequest mcpDelivery class equals: GtLStrictRunMcpDelivery.
	anOfferingRequest := GtLWorkbenchExamples new request.
	anOfferingRequest workbench system
		exampleFormChoiceClasses: {GtLExampleClientMcpDelivery}.
	self
		assert: (anOfferingRequest useMcpDeliveryChoice: #exampleClient) lastRefusal isNil.
	self
		assert: anOfferingRequest mcpDelivery class
		equals: GtLExampleClientMcpDelivery.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchMcpDeliveryExamples >> eachOfferedDeliveryIsTakenAndNoOther [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-15.3 for each agent and run mode the MCP deliveries the form offers (offeredChoicesOf: #mcpDelivery) are exactly the ones useMcpDeliveryChoice: takes, and the request names its delivery as the offer does: Claude Code and Codex are offered the same deliveries in both run modes'>
	| aWorkbench aNewRequest theCandidates theRows |
	aWorkbench := GtLWorkbenchCodexAcpExamples new acpWorkbench.
	aNewRequest := [ :aSelector | 
		(GtLWorkbenchAcpExamples new acpRequestIn: aWorkbench)
			perform: aSelector;
			yourself ].
	theCandidates := #(#strictRunFile #runFile #agentFolder #codexRunOnly #codexConfig #email).
	theRows := OrderedDictionary new.
	#(#useClaudeInTerminal #useClaudeThroughAcp #useCodexInTerminal #useCodexThroughAcp)
		do: [ :aSelector | 
			| aRequest theOffered |
			aRequest := aNewRequest value: aSelector.
			theOffered := (aRequest offeredChoicesOf: #mcpDelivery) asArray.
			self
				assert: ((theOffered collect: [ :each | each key ])
						includes: (aRequest spec agentKind mcpDeliveryChoiceIn: aRequest spec runMode)).
			theRows
				at: aSelector
				put: {theOffered collect: [ :each | each key ].
						theCandidates
							select: [ :aChoice | 
								((aNewRequest value: aSelector)
									useMcpDeliveryChoice: aChoice;
									lastRefusal) isNil ].
						aRequest mcpDeliveryLabel} ].
	self
		assert: theRows
		equals: (OrderedDictionary new
				at: #useClaudeInTerminal
					put: {#(#strictRunFile #runFile #agentFolder).
							#(#strictRunFile #runFile #agentFolder).
							'Only the run''s servers (strict)'};
				at: #useClaudeThroughAcp
					put: {#(#strictRunFile #runFile #agentFolder).
							#(#strictRunFile #runFile #agentFolder).
							'Only the run''s servers (strict)'};
				at: #useCodexInTerminal
					put: {#(#codexRunOnly #codexConfig).
							#(#codexRunOnly #codexConfig).
							'Only the run''s servers (the Codex configuration''s own are turned off)'};
				at: #useCodexThroughAcp
					put: {#(#codexRunOnly #codexConfig).
							#(#codexRunOnly #codexConfig).
							'Only the run''s servers (the Codex configuration''s own are turned off)'};
				yourself).
	self
		assert: ((aNewRequest value: #useCodexThroughAcp) offeredChoicesOf: #mcpDelivery)
				asArray
		equals: {#codexRunOnly
					-> 'Only the run''s servers (the Codex configuration''s own are turned off)'.
				#codexConfig -> 'The run''s and the Codex configuration''s servers'}.
	^ theRows
]

{ #category : 'examples' }
GtLWorkbenchMcpDeliveryExamples >> folderDeliveryKeepsTheServerTheImageWrote [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 the folder delivery skips a server name the folder sets itself, as the agent image writes its own entry with the port it bound: the folder''s entry stays, the name is still enabled, and the Prepare launch step says it was kept'>
	| anExamples aWorkbench anImageEntry aFolder aRequest aWorkSession |
	anExamples := GtLWorkbenchExamples new.
	aWorkbench := anExamples memoryWorkbench.
	anImageEntry := anExamples httpEntryAt: 'http://localhost:8305/'.
	aFolder := anExamples
			usersFolderIn: aWorkbench
			files: {'.mcp.json' -> (anExamples mcpJsonWith: 'gtoolkit' at: anImageEntry)}
					asOrderedDictionary.
	aRequest := self requestIn: aWorkbench delivery: #agentFolder.
	aRequest useExistingAgentFolder: aFolder fullName.
	aWorkSession := self create: aRequest.
	self
		assert: (((self folderJsonOf: aWorkSession at: '.mcp.json') at: 'mcpServers')
				at: 'gtoolkit')
		equals: anImageEntry.
	self
		assert: ((self folderJsonOf: aWorkSession at: '.claude/settings.local.json')
				at: 'enabledMcpjsonServers') asArray
		equals: #('gtoolkit').
	self
		assert: ((anExamples prepareLaunchMessageOf: aWorkSession)
				endsWith: 'gtoolkit (the agent image''s)').
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchMcpDeliveryExamples >> folderDeliveryLeavesNothingInTheUsersFolderAfterDelete [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 deleting the last work session on a user''s own folder takes out the servers and the enabled names the folder delivery wrote, and keeps the folder''s own servers; the settings file the workbench created goes when it ends empty, whichever of its writers empties it last'>
	| anExamples aWorkbench anOwnServer aFolder aRequest aWorkSession |
	anExamples := GtLWorkbenchExamples new.
	aWorkbench := anExamples memoryWorkbench.
	anOwnServer := anExamples httpEntryAt: 'https://docs.example.com/mcp'.
	aFolder := anExamples
			usersFolderIn: aWorkbench
			files: {'.mcp.json' -> (anExamples mcpJsonWith: 'docs' at: anOwnServer)}
					asOrderedDictionary.
	aRequest := self requestIn: aWorkbench delivery: #agentFolder.
	aRequest useExistingAgentFolder: aFolder fullName.
	aWorkSession := self create: aRequest.
	self
		assert: ((self folderJsonOf: aWorkSession at: '.mcp.json') at: 'mcpServers') keys
				asArray
		equals: #('docs' 'gtoolkit').
	self assert: (aFolder / '.claude' / 'settings.local.json') exists.
	self assert: aWorkSession stopAgent isDone.
	self assert: aWorkSession stopImage isDone.
	self assert: aWorkSession delete isDone.
	self
		assert: (GtLCanonicalJson readFile: aFolder / '.mcp.json')
		equals: (anExamples mcpJsonWith: 'docs' at: anOwnServer).
	self assert: (aFolder / '.claude' / 'settings.local.json') exists not.
	self assert: (aFolder / '.gtl-workbench.json') exists not.
	^ aFolder
]

{ #category : 'examples' }
GtLWorkbenchMcpDeliveryExamples >> folderDeliveryPassesNoMcpFlagAndWritesTheFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 the agent folder''s .mcp.json: the agent image''s server is a key mcpServers.<name> of .mcp.json that the agent image writes at its start, enabled in settings.local.json so Claude in Terminal does not ask to approve it, and the command line has no MCP flag; the Prepare launch step says the server is the agent image''s and writes none of it'>
	| aWorkbench aWorkSession aLine |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkSession := self
			create: (self requestIn: aWorkbench delivery: #agentFolder).
	aLine := GtLWorkbenchExamples new commandLineOf: aWorkSession.
	self assert: (aLine includesSubstring: '--mcp-config') not.
	self assert: (aLine includesSubstring: 'strict') not.
	self
		assert: ((self folderJsonOf: aWorkSession at: '.mcp.json') at: 'mcpServers')
		equals: (OrderedDictionary new
				at: 'gtoolkit'
					put: (GtLWorkbenchExamples new httpEntryAt: 'http://127.0.0.1:8300/');
				yourself).
	self
		assert: ((self folderJsonOf: aWorkSession at: '.claude/settings.local.json')
				at: 'enabledMcpjsonServers') asArray
		equals: #('gtoolkit').
	self
		assert: ((GtLWorkbenchExamples new prepareLaunchMessageOf: aWorkSession)
				endsWith: 'the agent folder''s .mcp.json: no other server of the run; gtoolkit (the agent image''s)').
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchMcpDeliveryExamples >> folderDeliveryThroughAcpSendsNoServers [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 through ACP the folder delivery sends no server in the request (the adapter reads the project''s .mcp.json, checked live with claude-agent-acp 0.114.0) and writes them into the folder as in Terminal; the strict delivery sends them as before'>
	| anAcp aWorkbench aRequest aWorkSession aJson |
	anAcp := GtLWorkbenchAcpExamples new.
	aWorkbench := anAcp workbenchWithNpm: #installs.
	anAcp acpImageOf: aWorkbench.
	aRequest := anAcp acpRequestIn: aWorkbench.
	self assert: (aRequest useMcpDeliveryChoice: #agentFolder) lastRefusal isNil.
	aWorkSession := self create: aRequest.
	aJson := STONJSON
			fromString: (aWorkSession
					fileNamed: 'acp-' , aWorkSession agent currentRun launchId , '.json')
					contents.
	self assert: (aJson at: 'mcpServers') isEmpty.
	self
		assert: (((self folderJsonOf: aWorkSession at: '.mcp.json') at: 'mcpServers')
				includesKey: 'gtoolkit').
	aRequest := anAcp acpRequestIn: aWorkbench.
	aWorkSession := self create: aRequest.
	aJson := STONJSON
			fromString: (aWorkSession
					fileNamed: 'acp-' , aWorkSession agent currentRun launchId , '.json')
					contents.
	self
		assert: ((aJson at: 'mcpServers') collect: [ :each | each at: 'name' ]) asArray
		equals: #('gtoolkit').
	self assert: (aWorkSession agentFolder directory / '.mcp.json') exists not.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchMcpDeliveryExamples >> folderDeliveryWritesTheRunsOtherServersAgainAtEveryLaunch [
	"The folder delivery's servers other than the agent image's own are the run's: each launch writes them again into the agent folder's .mcp.json, also when the user removed them since, and enables them again in settings.local.json, as entries of the mcpDelivery group of the work session. The agent image's server is left to the image."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 the run''s other servers of the folder delivery are written again into .mcp.json at every launch, enabled again in settings.local.json, and kept in the mcpDelivery group of the work session; the agent image''s own server is the image''s'>
	| aWorkbench aRequest aWorkSession aFile aJson aLocal theRows |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := self requestIn: aWorkbench delivery: #agentFolder.
	self
		assert: (aRequest
				addMcpServerConfiguration: (GtLHttpMcpServer new
						name: 'docs';
						url: 'https://docs.example.com/mcp';
						yourself)) lastRefusal isNil.
	aWorkSession := self create: aRequest.
	aFile := aWorkSession agentFolder directory / '.mcp.json'.
	aJson := GtLCanonicalJson readFile: aFile.
	(aJson at: 'mcpServers') removeKey: 'docs'.
	GtLCanonicalJson write: aJson toFile: aFile.
	aLocal := aWorkSession agentFolder directory / '.claude'
			/ 'settings.local.json'.
	aJson := GtLCanonicalJson readFile: aLocal.
	aJson at: 'enabledMcpjsonServers' put: #('gtoolkit').
	GtLCanonicalJson write: aJson toFile: aLocal.
	self assert: aWorkSession stopAgent isDone.
	self
		assert: (aWorkSession launch: (GtLAgentLaunch newConversationWith: 'Next task')) isDone.
	self
		assert: (((self folderJsonOf: aWorkSession at: '.mcp.json') at: 'mcpServers') at: 'docs')
		equals: (GtLWorkbenchExamples new httpEntryAt: 'https://docs.example.com/mcp').
	self
		assert: ((self folderJsonOf: aWorkSession at: '.claude/settings.local.json')
				at: 'enabledMcpjsonServers') asArray
		equals: #('gtoolkit' 'docs').
	theRows := (aWorkSession agentFolder manifestRows collect: [ :each | each key ])
			asArray.
	self
		assert: (theRows
				includes: 'mcpDelivery/' , aWorkSession name , ': key .mcp.json mcpServers.docs').
	self
		assert: (theRows
				includes: 'mcpDelivery/' , aWorkSession name
						, ': list .claude/settings.local.json enabledMcpjsonServers').
	self
		assert: (theRows
				noneSatisfy: [ :each | 
					(each beginsWith: 'mcpDelivery/')
						and: [ each includesSubstring: 'mcpServers.gtoolkit' ] ]).
	self
		assert: ((GtLWorkbenchExamples new prepareLaunchMessageOf: aWorkSession)
				endsWith: 'the agent folder''s .mcp.json: docs; gtoolkit (the agent image''s)').
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchMcpDeliveryExamples >> folderJsonOf: aWorkSession at: aRelativePath [
	^ GtLCanonicalJson
		readFile: (aWorkSession agentFolder directory resolveString: aRelativePath)
]

{ #category : 'examples' }
GtLWorkbenchMcpDeliveryExamples >> headersHelperIsRefusedThroughAcp [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 the ACP request (session/new) cannot carry a headers helper: a request through ACP that sends its servers is refused with the reason, which names what carries it for Claude Code (the agent folder''s .mcp.json or Claude Code in Terminal), as the server''s Configuration view does; with the agent folder''s .mcp.json, which Claude reads, it is valid'>
	| anAcp aWorkbench aRequest aServer theProblems |
	anAcp := GtLWorkbenchAcpExamples new.
	aWorkbench := anAcp workbenchWithNpm: #installs.
	aRequest := anAcp acpRequestIn: aWorkbench.
	aServer := GtLHttpMcpServer new
			name: 'entra';
			url: 'https://tools.example.com/mcp';
			headersHelper: '.claude/helpers/entra-token.sh';
			yourself.
	self assert: (aRequest addMcpServerConfiguration: aServer) lastRefusal isNil.
	theProblems := aRequest validate collect: [ :each | each text ].
	self
		assert: theProblems asArray
		equals: #('the headers helper of the MCP server entra needs the agent folder''s .mcp.json or Claude Code in Terminal: the ACP request cannot carry it').
	self
		assert: (aServer configurationText
				includesSubstring: 'ACP adapter (session/new), one of mcpServers:' , String cr , theProblems first).
	self assert: (aRequest useMcpDeliveryChoice: #agentFolder) lastRefusal isNil.
	self assert: aRequest validate isEmpty.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchMcpDeliveryExamples >> headersHelperReachesTheMcpConfiguration [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 an HTTP server may name a headers helper, a command that prints the headers, never a secret: the run''s MCP configuration has it, the record keeps it, and a server without one writes its record as before'>
	| aServer aWorkbench aRequest aWorkSession anEntry |
	aServer := GtLHttpMcpServer new
			name: 'entra';
			url: 'https://tools.example.com/mcp';
			headersHelper: '.claude/helpers/entra-token.sh';
			yourself.
	self
		assert: (GtLMcpServerConfiguration fromSpecDictionary: aServer asSpecDictionary)
				headersHelper
		equals: '.claude/helpers/entra-token.sh'.
	self
		assert: ((GtLHttpMcpServer new
				name: 'docs';
				url: 'https://docs.example.com/mcp';
				yourself) asSpecDictionary includesKey: 'headersHelper') not.
	self
		assert: (aServer formFields collect: [ :each | each key ]) asArray
		equals: #(#name #url #headersText #headersHelperText).
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self assert: (aRequest addMcpServerConfiguration: aServer) lastRefusal isNil.
	self assert: aRequest validate isEmpty.
	aWorkSession := self create: aRequest.
	anEntry := ((GtLCanonicalJson
			readFile: (aWorkSession mcpConfigurationFileOf: aWorkSession agent currentRun))
			at: 'mcpServers') at: 'entra'.
	self
		assert: (anEntry at: 'headersHelper')
		equals: '.claude/helpers/entra-token.sh'.
	self assert: (anEntry at: 'url') equals: 'https://tools.example.com/mcp'.
	^ aWorkSession
]

{ #category : 'fixtures' }
GtLWorkbenchMcpDeliveryExamples >> requestIn: aWorkbench delivery: aChoice [
	| aRequest |
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self assert: (aRequest useMcpDeliveryChoice: aChoice) lastRefusal isNil.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchMcpDeliveryExamples >> runDeliveryOmitsStrict [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 the run file without strict: --mcp-config only, so the folder''s, the user''s and the subagents'' servers load too; the choice is persisted by its type'>
	| aKind aRecord aLine |
	aKind := GtLClaudeCodeAgentKind new
			mcpDelivery: GtLRunMcpDelivery new;
			yourself.
	aRecord := aKind asSpecDictionary.
	self
		assert: (aRecord at: 'mcpDelivery')
		equals: (OrderedDictionary new
				at: 'type' put: 'runFile';
				yourself).
	self
		assert: (GtLAgentKind fromSpecDictionary: aRecord) mcpDelivery class
		equals: GtLRunMcpDelivery.
	aLine := aKind
			freshCommandLineWithMcpConfiguration: FileSystem memory / 'mcp-run001.json'
			prompt: nil
			shell: GtLPosixShell new.
	self assert: (aLine endsWith: ' --mcp-config ''/mcp-run001.json''').
	self assert: (aLine includesSubstring: 'strict') not.
	^ aKind
]

{ #category : 'examples' }
GtLWorkbenchMcpDeliveryExamples >> strictDeliveryIsTheDefaultOfOlderSpecs [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 the record of a Claude agent kind as the workbench wrote it before MCP deliveries (c4b) reads as the strict run file: --mcp-config <run file> --strict-mcp-config; written back it is the same record, so its configuration digest (canonical, GtLCanonicalJson) still matches'>
	| aRecord aKind aLine |
	aRecord := (NeoJSONReader
			on: '{"type":"claudeCode","executable":"claude","settings":{"model":null,"contextSize":"modelDefault","effort":null,"ultracode":false,"permissionMode":"auto","language":"English"},"setup":{"type":"bedrock","configDirectory":null,"awsProfile":null,"awsRegion":null,"modelIds":{},"awsAuthRefresh":null,"settingsFile":".claude/settings.local.json"}}'
					readStream)
			mapClass: OrderedDictionary;
			next.
	aKind := GtLAgentKind fromSpecDictionary: aRecord.
	self assert: aKind mcpDelivery class equals: GtLStrictRunMcpDelivery.
	self assert: aKind asSpecDictionary equals: aRecord.
	self
		assert: (GtLCanonicalJson
				digestOf: {aKind asSpecDictionary.
						#()})
		equals: 'cfd6a75bf075260b'.
	aLine := aKind
			freshCommandLineWithMcpConfiguration: FileSystem memory / 'mcp-run001.json'
			prompt: nil
			shell: GtLPosixShell new.
	self
		assert: (aLine endsWith: ' --mcp-config ''/mcp-run001.json'' --strict-mcp-config').
	self assert: aKind mcpDelivery sendsServersThroughAcp.
	^ aKind
]

{ #category : 'examples' }
GtLWorkbenchMcpDeliveryExamples >> twoWorkSessionsOnOneFolderNeedServerNamesWithTheirPort [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.3 two work sessions that write their servers into one user folder''s .mcp.json cannot both deliver a server name without its port (one key would point both agents at one image): the New session form refuses it with the reason; with <port> in the name the agent image of each writes its own record, a launch of one keeps the other''s server, and deleting one takes out only its own'>
	| anExamples aWorkbench aFolder aFirst aRequest aSecond theServers |
	anExamples := GtLWorkbenchExamples new.
	aWorkbench := anExamples memoryWorkbench.
	aFolder := anExamples usersFolderIn: aWorkbench files: OrderedDictionary new.
	aRequest := self requestIn: aWorkbench delivery: #agentFolder.
	aRequest useExistingAgentFolder: aFolder fullName.
	aFirst := self create: aRequest.
	aRequest := self requestIn: aWorkbench delivery: #agentFolder.
	aRequest useExistingAgentFolder: aFolder fullName.
	self
		assert: (aRequest validate collect: [ :each | each text ]) asArray
		equals: {aFirst name
					, ' writes its MCP server gtoolkit into this agent folder''s .mcp.json too: one key cannot point both agents at their images; give the server a name with <port> (serverName), or choose another MCP delivery or folder'}.
	(aRequest draftSpec services detect: [ :each | each isMcp ]) options
		at: 'serverName'
		put: 'gtoolkit_<port>'.
	self assert: aRequest validate isEmpty.
	aSecond := self create: aRequest.
	self assert: aFirst stopAgent isDone.
	self
		assert: (aFirst launch: (GtLAgentLaunch newConversationWith: 'Next task')) isDone.
	theServers := (GtLCanonicalJson readFile: aFolder / '.mcp.json')
			at: 'mcpServers'.
	self
		assert: theServers
		equals: (OrderedDictionary new
				at: 'gtoolkit' put: (anExamples httpEntryAt: 'http://127.0.0.1:8300/');
				at: 'gtoolkit_8301' put: (anExamples httpEntryAt: 'http://127.0.0.1:8301/');
				yourself).
	self
		assert: ((aFirst agentFolder records collect: [ :each | each name ]) asSet
				includesAll: {aFirst name , '/workbench'.
						aSecond name , '/workbench'}).
	self assert: aSecond stopAgent isDone.
	self assert: aSecond stopImage isDone.
	self assert: aSecond delete isDone.
	self
		assert: ((GtLCanonicalJson readFile: aFolder / '.mcp.json') at: 'mcpServers') keys
				asArray
		equals: #('gtoolkit').
	self
		assert: ((GtLCanonicalJson readFile: aFolder / '.claude' / 'settings.local.json')
				at: 'enabledMcpjsonServers') asArray
		equals: #('gtoolkit').
	^ aFirst
]
