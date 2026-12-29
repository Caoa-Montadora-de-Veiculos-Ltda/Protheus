#INCLUDE "PROTHEUS.CH"
#INCLUDE "RWMAKE.CH" 
#INCLUDE "TOPCONN.CH"

/*/{Protheus.doc} CPAPUICMS

Ponto de Entrada para compementar a gravação no Titulo a pagar na Apuração de ICMS

@author Gilvan Reis
@since 26/01/2026
@see F0129101()

/*/
User Function CPAPUICMS()
	
	//Define o TP SAP de acordo com a natureza - Chamado 000291/000541
	If ExistBlock("F0129101")                   
		U_F0129101(FUNNAME())
	Endif

Return .T.
