Extension { #name : 'EpBehaviorNameChange' }

{ #category : '*Gt4Llm-Workbench-Session' }
EpBehaviorNameChange >> gtlBehaviorNameThatMustExist [
	"A rename needs the old name."

	^ self oldName
]
