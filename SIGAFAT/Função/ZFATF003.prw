#INCLUDE "PROTHEUS.CH"
#INCLUDE "RWMAKE.CH"
#INCLUDE "TOPCONN.CH"
#INCLUDE "TBICONN.CH"
#INCLUDE "DBSTRUCT.CH"
#INCLUDE "MSGRAPHI.CH"
#INCLUDE "FWMVCDEF.CH"
#INCLUDE 'parmtype.ch'
/*/{Protheus.doc} U_ZFATF003
@param  	
@author 	Antonio Oliveira
@version  	P12.1.23
@since  	20/03/20
@return  	SX1 pergunta "ZFATF005  "
@obs       
@project
@history    carrega dados padrões para o acols do PV
/*/
User Function ZFATF003()
Local   _aArea   := GetArea()
Local   _cPermis := AllTrim(SuperGetMV("CAOA_PERM",.F.,"000356")) //Usuário c/ permissão de emissão de NF
Local   _cVeiculo:= AllTrim(SuperGetMv('CAOA_NFR08',.F.,"VEIA;HHCH")) //Grupo de veículos p/ faturamento
Local   _cCodUsu := RetCodUsr()
Local   _cPerg   := "ZFATF005  "
Local   _nLaco   := 0
Local   _cTes    := aCols[1][13]
Local   _cLocal  := " "
Local   _cOperac := " "
Local   _cCusto  := " "
Local   _lRet    := .F.
Private _cGrupo  := " "
Private _cMovto  := " "
Private _cProduto:= aCols[1][2]

dbSelectArea( "SX1" )
dbSetOrder( 1 )

VerProd(_cProduto)
VerMov(_cTes)

If _cGrupo $ _cVeiculo   //Veículos
    If _cMovto <> 'S'    //Verificar se é remessa
        If _cCodUsu $ _cPermis
            _lRet := .T.
        Else
            MsgInfo("Usuário sem permissão p/ emitir NF de remessa. " , " [ZFATF003]")
            _lRet := .F.
        EndIf
    EndIf
Else
   _lRet := .T.
EndIf

IF _lRet

   If !( DbSeek( _cPerg + '01') )
       //RecLock("SX1",.T.)
       //SX1->X1_TES   := _cTes   
       //SX1->X1_LOCAL := _cLocal
       //SX1->X1_OPER  := _cOperac
       //SX1->X1_CCUS  := _cCusto
       //MsUnlock()	
   Else
      For _nLaco := 1 to 04    //Numero de perguntas no SX1
         DO CASE
         CASE _nLaco = 1
            RecLock("SX1",.F.)
            SX1->X1_CNT01 := _cTes
            MsUnlock()
         CASE _nLaco = 2
            DbSeek( _cPerg + '02')
            RecLock("SX1",.F.)
            SX1->X1_CNT01 := _cLocal
            MsUnlock()
         CASE _nLaco = 3
            DbSeek( _cPerg + '03')
            RecLock("SX1",.F.)
            SX1->X1_CNT01 := _cOperac 
            MsUnlock()
         CASE _nLaco = 4
            DbSeek( _cPerg + '04')
            RecLock("SX1",.F.)
            SX1->X1_CNT01 := _cCusto 
            MsUnlock()
         ENDCASE
      Next

   EndIF

EndIF

RestArea(_aArea)
Return(.T.)


/*/{Protheus.doc} VerProd  
@param      cProduto	
@author    	Antonio Oliveira
@version  	P12.1.24
@since  	   18/07/2025
@return  	_cGrupo
@obs       
@project
@history    Verificar se o Produto É DO GRUPO DE VEÍCULO
/*/
Static Function VerProd(_cProduto)
	Local _lRes	  := .F. 
	Local _cQy	  := " "
	Local _cAlias := "PRO"

	_cQy := " SELECT B1_COD,B1_GRUPO " + CRLF 
	_cQy += "  FROM " + RetSQLName("SB1") + CRLF 
	_cQy += " WHERE " + CRLF 
	_cQy += " 	D_E_L_E_T_ = ' ' " + CRLF 
	_cQy += " AND B1_FILIAL = '" + xfilial('SB1') + "' " + CRLF 
	_cQy += " AND B1_COD = '"    + _cProduto + "' " + CRLF  

	_cQy := ChangeQuery(_cQy)
	TcQuery _cQy new Alias (_cAlias)

   IF !(_cAlias)->(EOF())
      _cGrupo := (_cAlias)->B1_GRUPO
      _lRes   := .T.
   ELSE
      _lRes   := .F.
   ENDIF

	(_cAlias)->(DbCloseArea())

Return(_lRes)


/*/{Protheus.doc} VerProd  
@param      cProduto	
@author    	Antonio Oliveira
@version  	P12.1.24
@since  	   18/07/2025
@return  	_cGrupo
@obs       
@project
@history    Verificar se o Produto É DO GRUPO DE VEÍCULO
/*/
Static Function VerMov(_cTes)
	Local _lRes	   := .F. 
	Local _cQy1	   := " "
	Local _cAlias1 := "REMS"

	_cQy1 := " SELECT F4_CODIGO,F4_DUPLIC " + CRLF 
	_cQy1 += "  FROM " + RetSQLName("SF4")  + CRLF 
	_cQy1 += " WHERE " + CRLF 
	_cQy1 += " 	D_E_L_E_T_ = ' ' " + CRLF 
	_cQy1 += " AND F4_FILIAL = '"    +  xfilial('SF4')  + "' " + CRLF 
	_cQy1 += " AND F4_CODIGO = '"    + _cProduto + "' " + CRLF 
	_cQy1 += " AND F4_DUPLIC = 'S'"  + CRLF     

	_cQy1 := ChangeQuery(_cQy1)
	TcQuery _cQy1 new Alias (_cAlias1)

	IF !(_cAlias1)->(EOF())
       _cMovto := 'S'
      _lRes   := .T.
   ELSE
      //MsgInfo("Não e´permitido NF de remessa. " , " [ZFATF003]")
      _lRes   := .F.
   ENDIF

	(_cAlias1)->(DbCloseArea())
Return(_lRes)
