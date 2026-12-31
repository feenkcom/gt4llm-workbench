"
I am the deleteWorkSession tool: I delete one stopped or incomplete work session.

Its session folder goes to the trash. Its agent folder is kept, except one inside the session folder, which goes with it; a user's own agent folder loses only what the workbench wrote into it ({{gtMethod:GtLWorkSessionDeletion>>#cleanAgentFolder:}}). As for each session of Delete unused, the Delete is planned when it is submitted, without a confirmation ({{gtMethod:GtLWorkSession>>#delete}}): the runner's confirmation rule refuses a plan that would lose work that exists nowhere else (uncommitted git work, the image's own Epicea changes), with what it would lose, and admits one that loses none ({{gtMethod:GtLDeletePlanner>>#refusalWithoutConfirmationOf:}}).
"
Class {
	#name : 'GtLDeleteWorkSessionTool',
	#superclass : 'GtLWorkSessionOperationTool',
	#category : 'Gt4Llm-Workbench-McpTools',
	#package : 'Gt4Llm-Workbench',
	#tag : 'McpTools'
}

{ #category : 'instance creation' }
GtLDeleteWorkSessionTool class >> deleteOne [
	^ self
		kindKey: #delete
		name: 'deleteWorkSession'
		description: 'Nobody confirms a plan through this tool, so work that exists nowhere else (uncommitted git work in its repositories, the image''s own changes) refuses it, and the error says what would be lost. Its agent folder is kept, but one inside the session folder goes with it, and a folder of the user''s own loses what the workbench wrote into it.'
]

{ #category : 'private' }
GtLDeleteWorkSessionTool >> submitTo: aWorkSession [
	^ aWorkSession delete
]
