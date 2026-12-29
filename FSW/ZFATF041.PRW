#INCLUDE "PROTHEUS.CH"
#INCLUDE "RWMAKE.CH"
#INCLUDE "TOPCONN.CH"
#INCLUDE "TBICONN.CH"
#INCLUDE "DBSTRUCT.CH"
#INCLUDE "MSGRAPHI.CH"
#INCLUDE "FWMVCDEF.CH"
#INCLUDE 'parmtype.ch'

/*/{Protheus.doc} U_ZFATF041
@param  	
@author 	Roberto Marques
@version  	P12.1.23
@since  	07/01/25
@           Pedido de Compras
@return  	Retorna TES INTELIGENTE QUE PERCENTE AO PRODUTO AUTOMATICAMENTE
@obs       
@project    CAOA - BACKOFFICE
@history    usado como gatilho no acols do C7_CODIGO
@history    05/08/2025;Wanderley M SIlva;Ajuste para gatilhar as validações do campo C7_TES, chamado 
/*/
User Function ZFATF041()
	Local _aArea      := GetArea()
	Local _aAreaSB1   := SB1->(GetArea())
	Local cResult     := ""
	Local _nPoCodP    := Ascan(aHeader,{|x| Alltrim(x[2]) == 'C7_PRODUTO' })
	Local _nTipo      := Ascan(aHeader,{|x| AllTrim(x[2]) == 'C7_OPER'})
	Local _nTES       := aScan(aHeader,{|x| AllTrim(x[2]) == 'C7_TES'})
	
	cResult := U_fsTesInt(1,acols[n][_nTipo],cA120Forn,cA120Loj,"F",acols[n][_nPoCodP],"C7_TES",,,,"SC7")
	
	If EmptY(cResult)
		cResult := SPACE(TamSX3("C7_TES")[1])
	EndIf

	acols[n][_nTES] := cResult
	M->C7_TES := cResult

	If !Empty(cResult)
		//Existcpo("SF4")
		MaAvalTes("E",M->C7_TES)
		MaFisRef("IT_TES","MT120",M->C7_TES)
	EndIF


	RestArea(_aAreaSB1)
	RestArea(_aArea)

Return(cResult)

