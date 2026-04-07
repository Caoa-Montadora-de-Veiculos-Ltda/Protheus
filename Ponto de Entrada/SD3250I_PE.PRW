#include 'totvs.ch'

/*/{Protheus.doc} SD3250I
Rdmake 	Ponto de Entrada após Gravação SD3
@type function
@author     DAC Denilso 
@single		19/06/2020
@version    Nao Informado
@since      00/00/0000
@return    	Logical, True para sucesso e False para falha
@project    CAOA - Automatizar o processo de apontamento
@menu       Nao Informado
/*/
User Function SD3250I()
	
	Local _aArea   := GetArea()
	Local _lRet    := .T.
	Local lLogProc := SuperGetMV("CAOA_LOGCUS", .F., .F.) //Ativa log de processo para monitoramento e auditoria 

	//Ponto de Entrada com chamas de funções não executar as mesmas no PE para possibilitar novas influsões sem maiores danos
	If FindFunction("U_ZPCPF007")
		If lLogProc
			ConOut("SD3250I - U_ZPCPF007 - " + DTOC(Date()) + " - " + Time())
		EndIf
		_lRet := U_ZPCPF007()
	Endif

	RestArea(_aArea)
Return _lRet

