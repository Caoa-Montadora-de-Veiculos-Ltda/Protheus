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

User Function ZFATF003( _nOpc )
Local _aArea   := GetArea()                                       As ARRAY
Local _nPos    := If(Type("n") == "N",n,1)                        As NUMERIC     
Local _nLaco   := 0                                               As NUMERIC

Local _cVeiculo:= AllTrim(SuperGetMv('CAOA_NFR08',.F.,"VEIA"))    As CHARACTER//Grupo de veículos p/ faturamento
//Local _cCodUsu := RetCodUsr()                                     As CHARACTER
Local _cPerg   := "ZFATF005  "                                    As CHARACTER
Local _cLocal  := " "                                             As CHARACTER
Local _cOperac := " "                                             As CHARACTER
Local _cCusto  := " "                                             As CHARACTER   
Local _cGrupo  := " "                                             As CHARACTER   
Local _cMovto  := " "                                             As CHARACTER
Local _cProduto:= aCols[_nPos,02]                                 As CHARACTER //aCols[1][2]                      
Local _cTes    := aCols[_nPos,13]                                 As CHARACTER  //aCols[1][13]                
Local _lRet    := .F.                                             As LOGICAL   

Default _nOpc  := 0
Begin Sequence 
   If _nOpc == 2 
      _lRet    := .T.
      Break 
   Endif
   SX1->(dbSetOrder( 1 ))

   _cGrupo := VerProd(_cProduto)
   If Empty(_cGrupo)
		FWAlertWarning("Geupo "+_cGrupo+" do Produto Codigo "+AllTrim(_cProduto)+" não localizado !","ATENCAO")
      Break 
   Endif 
   //Calidando devido a errolog DAC 06/08/2025
   If Valtype(_cTes) <> "C"
		FWAlertWarning("Campo TES  não informado do Produto Codigo "+AllTrim(_cProduto)+" !","ATENCAO")
      Break 
   Endif 
   _cMovto := VerMov(_cTes)
   
   If _cGrupo $ _cVeiculo .And. _cMovto == 'N'
      //Validar se pode executar programa na empresa e se esta liberdo para remessa
      _lRet := U_ZGENUSER( RetCodUsr() ,"ZFATF003" ,.T., .T.) 
      If !_lRet 
         MsgInfo("Usuário sem permissão p/ emitir Nota Fiscal de Veiculo sem Movimento Financeiro. " , " [ZFATF003]")
         Break 
      Endif
   Endif 


   If !SX1->( DbSeek( _cPerg + '01') )
      Break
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
   _lRet := .T.  //passou pelas validações
End Sequence 
RestArea(_aArea)
Return _lRet 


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
Local _cQy	   := " "                                                   As CHARACTER
Local _cAlias  := GetNextAlias()                                        As CHARACTER
Local _cGrupo  := ""                                                    As CHARACTER      

Default _cProduto := ""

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
   ENDIF

If Select((_cAlias)) <> 0
	(_cAlias)->(DbCloseArea())
	Ferase(_cAlias+GetDBExtension())
Endif 
Return _cGrupo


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
Local _cQy1	   := " "                                                   As CHARACTER
Local _cAlias  := GetNextAlias()                                        As CHARACTER
Local _cMovto  := "N"                                                    As CHARACTER      

Default _cTes  := ""

	_cQy1 := " SELECT F4_CODIGO, F4_DUPLIC " + CRLF 
	_cQy1 += "  FROM " + RetSQLName("SF4")  + CRLF 
	_cQy1 += " WHERE " + CRLF 
	_cQy1 += " 	D_E_L_E_T_ = ' ' " + CRLF 
	_cQy1 += " AND F4_FILIAL = '"    +  xfilial('SF4')  + "' " + CRLF 
	_cQy1 += " AND F4_CODIGO = '"    + _cTes + "' " + CRLF 
	_cQy1 += " AND F4_DUPLIC = 'N'"  + CRLF     

	_cQy1 := ChangeQuery(_cQy1)
	TcQuery _cQy1 new Alias (_cAlias)

	IF (_cAlias)->(EOF())
       _cMovto := 'S'
   ENDIF
If Select((_cAlias)) <> 0
	(_cAlias)->(DbCloseArea())
	Ferase(_cAlias+GetDBExtension())
Endif 
Return _cMovto
