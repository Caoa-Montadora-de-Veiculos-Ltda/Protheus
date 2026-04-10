#include "totvs.ch"
#include "Protheus.ch"

/*/{Protheus.doc} MSD2460
Ponto de Entrada criado na gravação dos Itens da NF, para executar um execblock criado pelo usuário após a gravação da tabela SD2.
@type function
@version 1.00 
@author indefinido
@since 00/00/0000
/*/
User Function MSD2460()
	
	If Findfunction("U_CMVEST04")
		U_CMVEST04()
	EndIf
	
	// Gravação de CD9 para NFS de Imobilização de Veículos
	If Findfunction("U_CMVVEI03")
		U_CMVVEI03()
	EndIf
Return
