Extension { #name : 'EpBehaviorNameChange' }

{ #category : '*Gt4Llm-Workbench-AgentImage' }
EpBehaviorNameChange >> gtlBehaviorNameThatMustExist [
	"A rename needs the old name."

	^ self oldName
]
